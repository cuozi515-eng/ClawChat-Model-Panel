using System;
using System.IO;
using System.Threading;
using System.Reflection;
using System.Collections.Generic;
using System.Windows.Forms;
using System.Drawing;
public class Verify{
 [STAThread] public static int Main(string[] args){try{return Run(args);}catch(Exception e){Console.Error.WriteLine(e.Message);return 1;}}
 static int Run(string[] args){
  var tmp=Path.Combine(Path.GetTempPath(),Guid.NewGuid().ToString("N"));Directory.CreateDirectory(tmp);
  var flags=BindingFlags.NonPublic|BindingFlags.Static;
  typeof(Routes).GetField("Root",flags).SetValue(null,tmp);
  typeof(Routes).GetField("Vault",flags).SetValue(null,Path.Combine(tmp,"test.dat"));
  Routes.Patch=Path.Combine(tmp,"patch.yml");
  typeof(LocalCipher).GetField("pass",flags).SetValue(null,Guid.NewGuid().ToString());
  var p=new Profile{Name="Local",Key="local-test-key",Url=args[0],Model="demo",Effort="default"};
  foreach(var api in Routes.Types){
   p.Api=api;
   if(Routes.Request(p,true,CancellationToken.None).GetAwaiter().GetResult()[0]!="demo")throw new Exception("list");
   Routes.Request(p,false,CancellationToken.None).GetAwaiter().GetResult();
   Console.WriteLine("PASS "+api);
  }
  p.Api=Routes.Types[0];p.Effort="high";
  var old="# profile\n[]\n";
  var yaml=Routes.Render(p,old);
  if(yaml.Contains(p.Key)||!yaml.Contains("reasoningEffort: high"))throw new Exception("unsafe patch");
  File.WriteAllText(Routes.Patch,old);
  Routes.Store(new List<Profile>(),new List<Profile>{p});
  if(Routes.Load()[0].Key!=p.Key||File.ReadAllText(Path.Combine(tmp,"test.dat")).Contains(p.Key))throw new Exception("store");
  Routes.Sync(p,false,false);
  if(File.ReadAllText(Routes.Patch)!=yaml)throw new Exception("write failed");
  File.AppendAllText(Routes.Patch,"changed");
  bool blocked=false;try{Routes.Sync(null,true,false);}catch{blocked=true;}
  if(!blocked)throw new Exception("external changes lost");
  File.WriteAllText(Routes.Patch,yaml);
  Routes.Sync(null,true,false);
  if(File.ReadAllText(Routes.Patch)!=old)throw new Exception("undo");
  var v1=Routes.Load();
  var edited=p.Copy();edited.Name="Updated";
  Routes.Store(v1,new List<Profile>{edited});
  if(Routes.Load()[0].Name!="Updated")throw new Exception("update");
  Routes.Store(Routes.Load(),new List<Profile>());
  if(Routes.Load().Count!=0)throw new Exception("delete");
  bool denied=false;try{Routes.ValidUrl("http://example.org/v1");}catch{denied=true;}
  if(!denied)throw new Exception("http guard");
  Console.WriteLine("PASS edit delete endpoint");
  Console.WriteLine("PASS vault, sync, conflict, restore");
  Application.EnableVisualStyles();
  using(var f=new ProviderWindow()){
   f.Shown+=delegate{var bm=new Bitmap(f.Width,f.Height);f.DrawToBitmap(bm,new Rectangle(0,0,f.Width,f.Height));bm.Save("api-view.png");f.Close();};f.ShowDialog();
  }
  return 0;
 }
}

