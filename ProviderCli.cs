using System;
using System.Linq;
using System.Threading;
using System.Diagnostics;
using System.Windows.Forms;
static class ProviderCli {
 static bool Confirm(string message){
  Console.WriteLine(message);
  Console.Write("输入 y 确认，其他输入取消  ");
  return string.Equals(Console.ReadLine(),"y",StringComparison.OrdinalIgnoreCase);
 }
 public static int Execute(string[] args){
  try{
   if(args.Length==1||args[1]=="--help"){
    Console.WriteLine("claw providers           管理服务商、录入密钥（窗口）\nclaw api list            查看本机配置\nclaw api models <名称>   查询模型\nclaw api test <名称>     一次文本测试\nclaw api sync <名称>     同步并启动 ClawChat\nclaw api restore         撤销同步");
    return 0;
   }
   string op=args[1];
   if(op=="restore"&&args.Length==2){
    if(!Confirm("是否恢复首次同步前的 ClawChat Harness 配置？"))return 2;
    Routes.Sync(null,true,false);Console.WriteLine("已恢复。");return 0;
   }
   var profiles=Routes.Load();
   if(op=="list"&&args.Length==2){
    Console.WriteLine("上次同步："+(Routes.Active()??"无"));
    foreach(var a in profiles)Console.WriteLine("{0}  /  {1}  /  {2}  /  {3}",a.Name,a.Api,a.Model,a.Effort);
    if(profiles.Count==0)Console.WriteLine("暂无已保存的线路。运行 claw providers 添加。");
    return 0;
   }
   if(args.Length!=3||!(op=="test"||op=="sync"||op=="models"))throw new Exception("请运行 claw api --help");
   var p=profiles.SingleOrDefault(a=>a.Name==args[2]);
   if(p==null)throw new Exception("未找到此服务商。");
   Console.WriteLine("{0}  /  {1}  /  {2}",p.Name,p.Url,p.Model);
   if(op=="sync"){
    if(!Confirm("将修改专用配置，并将密钥传给 ClawChat 及其子进程。新会话可能使用该接口，是否继续？"))return 2;
    Routes.Sync(p,false,true);Console.WriteLine("已写入并请求启动。请核对新会话。");return 0;
   }
   if(!Confirm(op=="models"?"使用密钥请求模型列表？":"发送一次 Reply only OK 测试，可能产生费用。确认？"))return 2;
   var sw=Stopwatch.StartNew();
   var result=Routes.Request(p,op=="models",CancellationToken.None).GetAwaiter().GetResult();
   if(op=="models")foreach(var id in result)Console.WriteLine(id);
   Console.WriteLine("有效回复 · {0} ms",sw.ElapsedMilliseconds);return 0;
  }finally{LocalCipher.Clear();}
 }
}
