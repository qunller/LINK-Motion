using System;
using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.IO;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

class Phone : Form {
    readonly WebView2 view = new WebView2();
    readonly Timer timer = new Timer { Interval = 100 };
    readonly UdpClient link = new UdpClient(new IPEndPoint(IPAddress.Loopback,0));
    readonly Process parent;
    readonly string secret;
    readonly bool test;
    readonly bool preview;
    [STAThread]
    static void Main(string[] args) {
        Application.EnableVisualStyles();
        Application.Run(new Phone(args));
    }
    Phone(string[] args) {
        preview=args.Length==4 && args[3]=="--preview";
        test = args.Length==4 && args[3]=="--test";
        parent = Process.GetProcessById(int.Parse(args[0]));
        secret = args[2];
        link.Connect(IPAddress.Loopback, int.Parse(args[1]));
        var hello = Encoding.ASCII.GetBytes(secret);
        link.Send(hello,hello.Length);
        ShowInTaskbar=false;
        FormBorderStyle=FormBorderStyle.None;
        StartPosition=FormStartPosition.Manual;
        SetBounds(-16000,-16000,405,720);
        Opacity=1;
        timer.Interval=50;
        view.Dock = DockStyle.Fill;
        Controls.Add(view);
        timer.Tick += Poll;
        timer.Start();
        Shown += async delegate {
            try {
                var dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"LINK","Phone");
                var env = await CoreWebView2Environment.CreateAsync(null,dir,new CoreWebView2EnvironmentOptions("--disable-features=CalculateNativeWinOcclusion --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-renderer-backgrounding"));
                await view.EnsureCoreWebView2Async(env);
                view.CoreWebView2.PermissionRequested += (s,e) => e.State = CoreWebView2PermissionState.Deny;
                view.CoreWebView2.NewWindowRequested += (s,e) => e.Handled = true;
                if (!test) await StreamPage(view.CoreWebView2);
                if (preview) {
                    view.NavigateToString("<body style='background:#17466b;color:white;font-size:35px'>LINK / Screen test<div id='clock'></div><script>setInterval(()=>{if(document.getElementById('clock')) document.getElementById('clock').innerText=Date.now()},50);window.onkeydown=function(){document.body.style.backgroundColor='#08784c'; document.body.innerText='LINK / Next'}</script></body>");
                } else if (test) {
                    view.CoreWebView2.WebMessageReceived += (s,e) => {
                        if (e.TryGetWebMessageAsString()=="ArrowDown") { received=true; }
                    };
                    view.CoreWebView2.NavigationCompleted += async (s,e) => {
                        await Dispatch(view.CoreWebView2);
                    };
                    view.NavigateToString("<body style='background:#17466b;color:white;font-size:36px'>LINK / Screen test<script>onkeydown=e=>chrome.webview.postMessage(e.key)</script></body>");
                    Environment.ExitCode=2;
                    await System.Threading.Tasks.Task.Delay(5000);
                    if (!IsDisposed) Close();
                } else view.CoreWebView2.Navigate("https://www.douyin.com/?recommend=1");
            } catch (Exception) {
                if (test) { Environment.ExitCode=3; Close(); return; }
                Text = "需要 Microsoft Edge WebView2 Runtime";
            }
        };
    }
    protected override CreateParams CreateParams {
        get { var cp=base.CreateParams; cp.ExStyle |= 0x08000000 | 0x20 | 0x80; return cp; }
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    bool busy,received;
    int sequence;
    async void Poll(object sender, EventArgs e) {
        if (parent.HasExited) { Close(); return; }
        if (busy) return;
        busy=true;
        try {
            var web=view.CoreWebView2;
            while(link.Available>0) {
                IPEndPoint from=null;
                var msg=Encoding.ASCII.GetString(link.Receive(ref from));
                if (!msg.StartsWith(secret,StringComparison.Ordinal)) continue;
                var cmd=msg.Substring(secret.Length);
                if(cmd=="close"){ Close(); return; }
                Uri uri;
                if(web==null || (!preview && (!Uri.TryCreate(web.Source,UriKind.Absolute,out uri) || uri.Host!="www.douyin.com"))) continue;
                if(cmd=="next") {
                    await Dispatch(web);
                    if(preview) {
                        var check=Encoding.ASCII.GetBytes("preview:"+await web.ExecuteScriptAsync("document.body.innerText"));
                        link.Send(check,check.Length);
                    }
                }
                if(cmd.StartsWith("tap,")) {
                    var a=cmd.Split(',');
                    int x,y;
                    if(a.Length!=3 || !Int32.TryParse(a[1],out x) || !Int32.TryParse(a[2],out y) || x<0 || x>=405 || y<0 || y>=720) continue;
                    foreach(var type in new[]{"mousePressed","mouseReleased"})
                        await web.CallDevToolsProtocolMethodAsync("Input.dispatchMouseEvent","{\"type\":\""+type+"\",\"x\":"+x+",\"y\":"+y+",\"button\":\"left\",\"clickCount\":1}");
                }
            }
            if(web==null || (!test && lastFrame.ElapsedMilliseconds<1500)) return;
            using(var frame=new MemoryStream()) {
                await web.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Jpeg,frame);
                var data=frame.ToArray();
                if(test && received && data.Length>5000) { Environment.ExitCode=0; Close(); return; }
                Publish(data);
            }
        } catch(Exception) { /* WebView may still be navigating. */ }
        finally { busy=false; }
    }
    readonly Stopwatch lastFrame=Stopwatch.StartNew();
    CoreWebView2DevToolsProtocolEventReceiver receiver;
    async System.Threading.Tasks.Task StreamPage(CoreWebView2 web) {
        try {
            receiver=web.GetDevToolsProtocolEventReceiver("Page.screencastFrame");
            receiver.DevToolsProtocolEventReceived+=async (s,e)=>{
                var json=e.ParameterObjectAsJson;
                var id=System.Text.RegularExpressions.Regex.Match(json,@"\x22sessionId\x22\s*:\s*(\d+)");
                if(!id.Success) return;
                try {
                    var pos=json.IndexOf("\"data\"",StringComparison.Ordinal);
                    int start=json.IndexOf('"',pos+6)+1;
                    int end=json.IndexOf('"',start);
                    Publish(Convert.FromBase64String(json.Substring(start,end-start)));
                    lastFrame.Restart();
                } catch(Exception) { /* Invalid or stale frame. */ }
                try { await web.CallDevToolsProtocolMethodAsync("Page.screencastFrameAck","{\"sessionId\":"+id.Groups[1].Value+"}"); }
                catch(Exception) { /* Closed. */ }
            };
            await web.CallDevToolsProtocolMethodAsync("Page.startScreencast","{\"format\":\"jpeg\",\"quality\":78,\"maxWidth\":405,\"maxHeight\":720,\"everyNthFrame\":1}");
        } catch(Exception) { /* Fall back to CapturePreviewAsync. */ }
    }
    void Publish(byte[] data) {
                int parts=(data.Length+47999)/48000;
                sequence=(sequence+1)%256;
                for(int i=0;i<parts;i++) {
                    int len=Math.Min(data.Length-i*48000,48000);
                    var buf=new byte[3+len];
                    buf[0]=(byte)sequence; buf[1]=(byte)i; buf[2]=(byte)parts;
                    Array.Copy(data,i*48000,buf,3,len);
                    link.Send(buf,buf.Length);
                }

    }
    async System.Threading.Tasks.Task Dispatch(CoreWebView2 web) {
        try {
            foreach (var type in new[]{"keyDown","keyUp"})
                await web.CallDevToolsProtocolMethodAsync("Input.dispatchKeyEvent",
                    "{\"type\":\""+type+"\",\"key\":\"ArrowDown\",\"code\":\"ArrowDown\",\"windowsVirtualKeyCode\":40}");
        } catch (Exception) { Text = "请点击抖音播放区后重试"; }
    }
}
