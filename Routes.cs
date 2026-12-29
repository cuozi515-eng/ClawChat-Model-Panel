using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Diagnostics;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Web.Script.Serialization;
using System.Net.Http;
using System.Threading.Tasks;
using System.Threading;

public class Profile {
 public string Name,Url,Key,Model,Api,Effort;
 public Profile Copy(){return (Profile)MemberwiseClone();}
}
public static class Routes {
 public static readonly string[] Types={"openai-completions","openai-responses","anthropic-messages","google-generative-ai"};
 public static readonly string[] Levels={"default","low","medium","high","max"};
 static string Root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"ClawChatModelPanel");
 static string Vault=Path.Combine(Root,"providers.dat");
 public static string Patch=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),@".dsh\profiles\clawchat\cordis.patch.yml");
 static JavaScriptSerializer Json(){return new JavaScriptSerializer(){MaxJsonLength=4194304};}
 static string Q(string v){return Json().Serialize(v);}
 static readonly Encoding Utf=new UTF8Encoding(false,true);
 public static string ValidUrl(string raw){
  Uri u;
  if(!Uri.TryCreate((raw??"").Trim(),UriKind.Absolute,out u)||u.UserInfo!=""||u.Query!=""||u.Fragment!=""||
   !(u.Scheme=="https"||u.Scheme=="http"&&(u.Host=="127.0.0.1"||u.Host=="[::1]"||u.Host=="localhost")))
   throw new Exception("请输入 HTTPS 接口根地址，不能包含账号、查询参数或片段。仅本机允许 HTTP。");
  return u.AbsoluteUri.TrimEnd('/');
 }
 public static void Validate(Profile p,bool needModel){
  p.Url=ValidUrl(p.Url); if(p.Url.Contains("$"))throw new Exception("地址中不能含变量。");
  if(!Types.Contains(p.Api)||!Levels.Contains(p.Effort))throw new Exception("协议或推理档位无效。");
  if(string.IsNullOrWhiteSpace(p.Key)||p.Key.Length>4096||!Regex.IsMatch(p.Key,@"\A[!-~]+\z"))throw new Exception("请填写正确的 API Key。");
  if(needModel&&!Regex.IsMatch(p.Model??"", @"\A[A-Za-z0-9][a-zA-Z0-9._:/@+-]{0,149}\z"))throw new Exception("请选择或手动输入有效模型 ID。");
 }
 public static List<Profile> Load(){
  if(!File.Exists(Vault))return new List<Profile>();
  try{return Json().Deserialize<List<Profile>>(Utf.GetString(LocalCipher.Open(File.ReadAllBytes(Vault))));}
  catch{throw new Exception("无法解锁。请检查保险库密码或登录原 Windows 账户。");}
 }
 static void Atomic(string file,byte[] bytes){
  string tmp=file+"."+Guid.NewGuid().ToString("N");
  try{File.WriteAllBytes(tmp,bytes);if(File.Exists(file))File.Replace(tmp,file,null);else File.Move(tmp,file);}
  finally{if(File.Exists(tmp))File.Delete(tmp);}
 }
 public static void Store(List<Profile> before,List<Profile> changed){
  Directory.CreateDirectory(Root);
  using(var guard=new FileStream(Vault+".lock",FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){
   if(Json().Serialize(Load())!=Json().Serialize(before))throw new Exception("其他窗口已更新服务商，请重新打开。");
   Atomic(Vault,LocalCipher.Seal(Utf.GetBytes(Json().Serialize(changed))));
  }
 }
 static string Endpoint(Profile p,bool list){
  string root=p.Url;
  if(p.Api==Types[2]&&!root.EndsWith("/v1"))root+="/v1";
  if(list)return root+"/models";
  if(p.Api==Types[3])return root+"/models/"+Uri.EscapeDataString(p.Model)+":generateContent";
  return root+(p.Api==Types[2]?"/messages":p.Api==Types[1]?"/responses":"/chat/completions");
 }
 public static async Task<string[]> Request(Profile p,bool list,CancellationToken cancel){
  Validate(p,!list);
  using(var handler=new HttpClientHandler{AllowAutoRedirect=false,UseCookies=false,UseProxy=!new Uri(p.Url).IsLoopback})
  using(var client=new HttpClient(handler))
  using(var req=new HttpRequestMessage(list?HttpMethod.Get:HttpMethod.Post,Endpoint(p,list))){
   client.Timeout=TimeSpan.FromSeconds(25);client.MaxResponseContentBufferSize=4194304;
   if(p.Api==Types[2]){req.Headers.Add("x-api-key",p.Key);req.Headers.Add("anthropic-version","2023-06-01");}
   else if(p.Api==Types[3])req.Headers.Add("x-goog-api-key",p.Key);
   else req.Headers.Add("Authorization","Bearer "+p.Key);
   if(!list){
    const string prompt="Reply only OK";
    var body=new Dictionary<string,object>();
    if(p.Api==Types[3]){
     body["contents"]=new[]{new{parts=new[]{new{text=prompt}}}};
     body["generationConfig"]=new{maxOutputTokens=64};
    }else{
     body["model"]=p.Model;
     if(p.Api==Types[1]){body["input"]=prompt;body["max_output_tokens"]=64;body["store"]=false;if(p.Effort!="default")body["reasoning"]=new{effort=p.Effort};}
     else{
      body["messages"]=new[]{new{role="user",content=prompt}};
      body["max_tokens"]=64;
      if(p.Api==Types[0]&&p.Effort!="default")body["reasoning_effort"]=p.Effort;
     }
    }
    req.Content=new StringContent(Json().Serialize(body),Encoding.UTF8,"application/json");
   }
   using(var res=await client.SendAsync(req,cancel).ConfigureAwait(false)){
    if(!res.IsSuccessStatusCode)throw new Exception("接口返回 HTTP "+(int)res.StatusCode+"。请检查地址、权限和协议。不会自动跟随重定向。");
    var txt=await res.Content.ReadAsStringAsync().ConfigureAwait(false);
    try{
     var obj=Json().Deserialize<Dictionary<string,object>>(txt);
     if(obj==null||obj.ContainsKey("error"))throw new Exception();
     if(list){
      var rows=(System.Collections.IEnumerable)obj[p.Api==Types[3]?"models":"data"];
      var ids=new List<string>();
      foreach(Dictionary<string,object> row in rows){
       var id=(string)row[p.Api==Types[3]?"name":"id"];
       if(p.Api==Types[3]&&id.StartsWith("models/"))id=id.Substring(7);
       if(Regex.IsMatch(id,@"\A[A-Za-z0-9][a-zA-Z0-9._:/@+-]{0,149}\z")&&!id.Contains(p.Key))ids.Add(id);
      }
      if(ids.Count==0)throw new Exception();
      return ids.Distinct().OrderBy(x=>x).Take(1000).ToArray();
     }
     var root=new[]{"choices","output","content","candidates"}[Array.IndexOf(Types,p.Api)];
     var replies=(System.Collections.IList)obj[root];
     foreach(Dictionary<string,object> reply in replies){var row=reply;
      object piece;
      if(root=="choices"&&row.TryGetValue("message",out piece)){
       object content;if(((Dictionary<string,object>)piece).TryGetValue("content",out content)&&!string.IsNullOrWhiteSpace(content as string))return new[]{"OK"};
      }
      if(root=="content"&&row.TryGetValue("text",out piece)&&!string.IsNullOrWhiteSpace(piece as string))return new[]{"OK"};
      if(root=="candidates"&&row.TryGetValue("content",out piece))row=(Dictionary<string,object>)piece;
      if(row.TryGetValue(root=="candidates"?"parts":"content",out piece)&&!(piece is string))
       foreach(Dictionary<string,object> part in (System.Collections.IEnumerable)piece)
        if(part.ContainsKey("text")&&!string.IsNullOrWhiteSpace(part["text"] as string))return new[]{"OK"};
     }
     throw new Exception();
    }catch{throw new Exception(list?"没有读到模型列表，可手动填写模型 ID。":"未检测到有效的文本回复，请检查模型和协议。");}
   }
  }
 }
 const string Begin="# CLAWPANEL API BEGIN", End="# CLAWPANEL API END";
 const string EnvName="CLAWPANEL_DSH_API_KEY";
 static string RestorePath{get{return Path.Combine(Root,"sync.dat");}}
 public static string Render(Profile p,string original){
  Validate(p,true);
  if(p.Api==Types[3])throw new Exception("Google 原生协议仅用于拉取与测试，暂不写入 Harness。");
  if(original.Contains("# PANEL BEGIN") && Regex.IsMatch(original,@"(?ms)^# PANEL BEGIN\r?\n- id: agent-default-model\r?\n  name: '@deepseek-ai/dsh-agent-default-model'\r?\n  config:\r?\n    provider: [\w.-]+\r?\n    model: [\w.-]+\r?\n(    reasoningEffort: [\w-]+\r?\n)?# PANEL END\r?\n"))original=Regex.Replace(original,@"(?ms)^# PANEL BEGIN\r?\n.*?^# PANEL END\r?\n",""); 
  if(original.Contains("# >>> clawchat managed")||original.Contains(Begin)||Regex.IsMatch(original,@"(?m)^\s*-?\s*id:\s*['""]?(agent-default-model|llm-pi-ai)\b"))
   throw new Exception("检测到运行中的连接或已有模型配置，已停止覆盖。请先退出 ClawChat，或恢复已有配置。");
  string rest=Regex.Replace(original,@"(?m)^\[\][ \t]*\r?$","");
  string url=p.Url;
  if(p.Api==Types[2]&&url.EndsWith("/v1"))url=url.Substring(0,url.Length-3);
  var lines=new List<string>{Begin,"- id: llm-pi-ai","  name: '@deepseek-ai/dsh-llm-pi-ai'","  config:","    providers:","      clawpanel-api:","        apiKeyEnv: "+EnvName,"        api: "+p.Api,"        baseURL: "+Q(url),"        models:","          - id: "+Q(p.Model)};
  if(p.Effort!="default"){lines.Add("            reasoningEfforts:");lines.Add("              "+p.Effort+": "+p.Effort);}
  lines.AddRange(new[]{"- id: agent-default-model","  name: '@deepseek-ai/dsh-agent-default-model'","  config:","    provider: clawpanel-api","    model: "+Q(p.Model)});
  if(p.Effort!="default")lines.Add("    reasoningEffort: "+p.Effort);
  lines.Add(End);
  return string.Join("\r\n",lines)+"\r\n"+rest;
 }
 public class Backup{public byte[] Original;public string Written;public string Name;}
 static Backup ReadBackup(){return Json().Deserialize<Backup>(Utf.GetString(LocalCipher.Open(File.ReadAllBytes(RestorePath))));}
 static string Decode(byte[] bytes){return Utf.GetString(bytes).TrimStart('\uFEFF');}
 public static string Active(){return File.Exists(RestorePath)?ReadBackup().Name:null;}
 public static void Sync(Profile p,bool undo,bool launch){
  if(Process.GetProcessesByName("ClawChat").Length>0)throw new Exception("请先从托盘完全退出 ClawChat，再操作同步或恢复。");
  if(!File.Exists(Patch))throw new Exception("未找到 ClawChat 的 Harness 配置。请先接入 DeepSeek Harness。");
  var exe=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),@"Programs\ClawChat\ClawChat.exe");
  if(launch&&!File.Exists(exe))throw new Exception("没有找到默认安装位置的 ClawChat.exe，未进行修改。");
  Directory.CreateDirectory(Root);
  using(var guard=new FileStream(RestorePath+".lock",FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){
   var now=File.ReadAllBytes(Patch);
   var old=File.Exists(RestorePath)?ReadBackup():null;
   if(old!=null&&Decode(now).Replace("\r\n","\n").TrimEnd()!=old.Written.Replace("\r\n","\n").TrimEnd()&&!old.Original.SequenceEqual(now))
    throw new Exception("ClawChat 配置已被外部修改，停止覆盖。请核对专用配置。");
   if(undo){
    if(old==null)throw new Exception("没有可恢复的同步记录。");
    Atomic(Patch,old.Original);
    if(!File.ReadAllBytes(Patch).SequenceEqual(old.Original))throw new Exception("恢复校验失败。");
    File.Delete(RestorePath);return;
   }
   var initial=old==null?now:old.Original;
   var next=Render(p,Decode(initial));
   var record=new Backup{Original=initial,Written=next,Name=p.Name};
   if(!now.SequenceEqual(File.ReadAllBytes(Patch)))throw new Exception("检测到并发修改，操作取消。");
   var last=old==null?null:File.ReadAllBytes(RestorePath);
   Atomic(RestorePath,LocalCipher.Seal(Utf.GetBytes(Json().Serialize(record))));
   try{
    Atomic(Patch,Utf.GetBytes(next));
    if(Decode(File.ReadAllBytes(Patch))!=next)throw new Exception("回读校验失败。");
    if(launch){
     var si=new ProcessStartInfo(exe){UseShellExecute=false,WorkingDirectory=Path.GetDirectoryName(exe)};
     si.EnvironmentVariables[EnvName]=p.Key;
     Process.Start(si);
    }
   }catch{
    if(Decode(File.ReadAllBytes(Patch))==next)Atomic(Patch,now);
    if(last==null)File.Delete(RestorePath);else Atomic(RestorePath,last);
    throw;
   }
  }
 }
}



