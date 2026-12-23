"""Send a matching preview and pose in one loopback datagram."""
import ctypes
import json
from pathlib import Path
import socket
import sys
import time

ROOT = Path(__file__).resolve().parent
port, parent, camera = map(int, sys.argv[1:4])
sample = "--sample" in sys.argv
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)


def send(status, jpeg=b"", **fields):
    packet = json.dumps(dict(state=status, **fields)).encode() + b"\n" + jpeg
    sock.sendto(packet, ("127.0.0.1", port))


def preview(cv2, frame):
    factor = min(416/frame.shape[1], 312/frame.shape[0], 1)
    small = cv2.resize(frame, None, fx=factor, fy=factor, interpolation=cv2.INTER_AREA)
    for quality in (80, 55, 25):
        ok, buf = cv2.imencode(".jpg", small, [cv2.IMWRITE_JPEG_QUALITY, quality])
        if ok and buf.size < 58000:
            return buf.tobytes()
    raise ValueError("preview too large")


def track():
    import cv2
    import mediapipe as mp
    from mediapipe.tasks.python import vision
    kernel = ctypes.windll.kernel32
    kernel.OpenProcess.restype = ctypes.c_void_p
    handle = ctypes.c_void_p(kernel.OpenProcess(0x100000, False, parent))
    if not handle.value:
        raise RuntimeError("Godot parent unavailable")
    opts = vision.PoseLandmarkerOptions(
        output_segmentation_masks=True,
        base_options=mp.tasks.BaseOptions(model_asset_buffer=(ROOT/"runtime/pose.task").read_bytes()),
        running_mode=vision.RunningMode.VIDEO)
    with vision.PoseLandmarker.create_from_options(opts) as model:
        send("camera")
        cap = None
        if sample:
            frame = cv2.imread(str(ROOT/"runtime/pose.jpg"))
        else:
            cap = cv2.VideoCapture(camera, cv2.CAP_DSHOW)
            if not cap.isOpened():
                cap.release()
                cap = cv2.VideoCapture(camera)
            if not cap.isOpened():
                send("offline")
                return
        try:
            last = 0
            while kernel.WaitForSingleObject(handle, 0) == 258:
                if cap is not None:
                    ok, frame = cap.read()
                    if not ok:
                        send("offline")
                        return
                stamp = max(last+1, time.monotonic_ns()//1000000)
                last = stamp
                rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
                result = model.detect_for_video(mp.Image(image_format=mp.ImageFormat.SRGB,
                                                          data=rgb), stamp)
                if result.pose_landmarks:
                    mask = result.segmentation_masks[0].numpy_view()
                    k = min(416/frame.shape[1], 312/frame.shape[0], 1)
                    small = cv2.resize(frame, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
                    matte = cv2.resize(mask.squeeze(), (small.shape[1], small.shape[0]))
                    alpha = ((matte-.22)*2.1).clip(0,1)[:,:,None]
                    cutout = (255-(255-small)*alpha).astype("uint8")
                    send("live", preview(cv2, cutout), ratio=frame.shape[1]/frame.shape[0],
                         world=[[round(p.x,4),round(p.y,4),round(p.z,4)]
                                for p in result.pose_world_landmarks[0]],
                         pts=[[round(p.x,5),round(p.y,5),round(p.visibility,3)]
                              for p in result.pose_landmarks[0]])
                else:
                    cutout = frame.copy()
                    cutout.fill(255)
                    send("empty", preview(cv2, cutout))
                if sample:
                    time.sleep(.05)
        finally:
            if cap is not None:
                cap.release()


if __name__ == "__main__":
    try:
        track()
    except Exception as error:
        send("error", reason=type(error).__name__)
        raise
