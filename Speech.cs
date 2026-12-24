using System;
using System.Net.Sockets;
using System.Text;
using System.Diagnostics;
using System.Speech.Recognition;
using System.Globalization;
class LocalSpeech {
  static int Main(string[] args) {
    try {
      using (var recognizer = new SpeechRecognitionEngine(new CultureInfo("zh-CN"))) {
        string[] phrases = {"打开菜单","继续游戏","两居室","回家","音游","左转","右转","模块管理","前进","停下","切换视角","打开手机","收起手机","棋房","简单","中等","困难","打开主卧","打开次卧","打开厨房","打开浴室","打开大门","躺下","起床","音乐游戏","废弃工厂","重新开始","开始挑战","重置物品","打开设置","音量加大","音量减小","提高亮度","降低亮度","重新定位","退出游戏","关闭语音","取消退出"};
        Array.Resize(ref phrases,phrases.Length+1);
        phrases[phrases.Length-1] = "确认退出";
        var grammar = new GrammarBuilder();
        grammar.Culture = recognizer.RecognizerInfo.Culture;
        grammar.Append(new Choices(phrases));
        recognizer.LoadGrammar(new Grammar(grammar));
        if(args.Length==1 && args[0]=="--test") {
          using (var synth = new System.Speech.Synthesis.SpeechSynthesizer())
          using (var stream = new System.IO.MemoryStream()) {
            synth.SelectVoiceByHints(System.Speech.Synthesis.VoiceGender.NotSet,System.Speech.Synthesis.VoiceAge.NotSet,0,grammar.Culture);
            synth.SetOutputToWaveStream(stream);
            synth.Speak("右转");
            synth.SetOutputToNull();
            stream.Position = 0;
            recognizer.SetInputToWaveStream(stream);
            var result = recognizer.Recognize();
            if(result==null) return 2;
            Console.WriteLine("Factory: "+(result.Text=="右转")+" confidence "+result.Confidence);
            return result.Text=="右转" && result.Confidence>=0.67f?0:3;
          }
        }
        if (args.Length==0) {Console.WriteLine(recognizer.RecognizerInfo.Name); return 0;}
        var parent = Process.GetProcessById(int.Parse(args[1]));
        using (var socket = new UdpClient("127.0.0.1",int.Parse(args[0]))) {
          Action<string> emit = message => {
            byte[] data = Encoding.UTF8.GetBytes(args[2]+message);
            socket.Send(data,data.Length);
          };
          recognizer.SpeechRecognized += (o,e) => {
            if(e.Result.Confidence>=0.67f) emit(e.Result.Text);
          };
          recognizer.SetInputToDefaultAudioDevice();
          recognizer.RecognizeAsync(RecognizeMode.Multiple);
          emit("OK");
          parent.WaitForExit();
          recognizer.RecognizeAsyncCancel();
        }
      }
      return 0;
    } catch(Exception e) { Console.Error.WriteLine(e.Message); return 1; }
  }
}
