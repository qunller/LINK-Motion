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
    [STAThread]
    static void Main(string[] args) {
        Application.EnableVisualStyles();
        Application.Run(new Phone(args));
    }
    Phone(string[] args) {
        test = args.Length==4 && args[3]=="--test";
        parent = Process.GetProcessById(int.Parse(args[0]));
        secret = args[2];
        link.Connect(IPAddress.Loopback, int.Parse(args[1]));
        var hello = Encoding.ASCII.GetBytes(secret);
        link.Send(hello,hello.Length);
        Text = "LINK  ·  抖音    /    左手上滑下一条";
        var area = Screen.PrimaryScreen.WorkingArea;
        int h = Math.Min(area.Height-50,880);
        StartPosition = FormStartPosition.Manual;
        SetBounds(area.Right-h*9/16-25,area.Top+20,h*9/16,h);
        view.Dock = DockStyle.Fill;
        Controls.Add(view);
        timer.Tick += Poll;
        timer.Start();
        Shown += async delegate {
            try {
                var dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"LINK","Phone");
                var env = await CoreWebView2Environment.CreateAsync(null,dir);
                await view.EnsureCoreWebView2Async(env);
                view.CoreWebView2.PermissionRequested += (s,e) => e.State = CoreWebView2PermissionState.Deny;
                view.CoreWebView2.NewWindowRequested += (s,e) => e.Handled = true;
                if (test) {
                    view.CoreWebView2.WebMessageReceived += (s,e) => {
                        if (e.TryGetWebMessageAsString()=="ArrowDown") { Environment.ExitCode=0; Close(); }
                    };
                    view.CoreWebView2.NavigationCompleted += async (s,e) => {
                        await Dispatch(view.CoreWebView2);
                    };
                    view.NavigateToString("<body><script>onkeydown=e=>chrome.webview.postMessage(e.key)</script></body>");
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
    async void Poll(object sender, EventArgs e) {
        if (parent.HasExited) { Close(); return; }
        if (link.Available==0) return;
        IPEndPoint from = null;
        var cmd = Encoding.ASCII.GetString(link.Receive(ref from));
        if (cmd == secret+"close") { Close(); return; }
        var web = view.CoreWebView2;
        if (cmd!=secret+"next" || web==null || !ContainsFocus) return;
        Uri uri;
        if (!Uri.TryCreate(web.Source,UriKind.Absolute,out uri) || uri.Host!="www.douyin.com") return;
        await Dispatch(web);
    }
    async System.Threading.Tasks.Task Dispatch(CoreWebView2 web) {
        try {
            foreach (var type in new[]{"keyDown","keyUp"})
                await web.CallDevToolsProtocolMethodAsync("Input.dispatchKeyEvent",
                    "{\"type\":\""+type+"\",\"key\":\"ArrowDown\",\"code\":\"ArrowDown\",\"windowsVirtualKeyCode\":40}");
        } catch (Exception) { Text = "请点击抖音播放区后重试"; }
    }
}
