using System;
using System.IO;
using System.Drawing;
using System.Windows.Forms;
using System.Linq;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using System.Diagnostics;

public class ProviderWindow:Form {
 List<Profile> data;
 ComboBox existing,protocol,models,eff;
 TextBox name,url,key;
 Label status,info;
 Button fetch,probe,save,sync,del,restore;
 CancellationTokenSource cancel=new CancellationTokenSource();
 Color ink=Color.FromArgb(22,39,61),teal=Color.FromArgb(7,112,96);
 int index=-1;
 bool loading=false,dirty=false;
 T Add<T>(T c,int x,int y,int w,int h,string text) where T:Control{
  c.SetBounds(x,y,w,h);c.Text=text;c.ForeColor=ink;
  Controls.Add(c);return c;
 }
 Label L(string s,int x,int y,int w){return Add(new Label{TextAlign=ContentAlignment.MiddleLeft},x,y,w,26,s);}
 ComboBox C(int x,int y,int w){return Add(new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,FlatStyle=FlatStyle.Flat,BackColor=Color.White},x,y,w,30,"");}
 Button B(string s,int x,int y,int w,bool primary,Action act){
  var b=Add(new Button{FlatStyle=FlatStyle.Flat,Cursor=Cursors.Hand},x,y,w,39,s);
  b.FlatAppearance.BorderSize=0;b.BackColor=primary?teal:Color.FromArgb(222,231,239);b.ForeColor=primary?Color.White:ink;
  b.Click+=delegate{try{act();}catch(Exception ex){Error(ex);}};return b;
 }
 void Error(Exception e){status.ForeColor=Color.Firebrick;status.Text=e.Message;}
 bool Ask(string s){return MessageBox.Show(this,s,"ClawPanel · 确认",MessageBoxButtons.YesNo,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)==DialogResult.Yes;}
 void Say(string s){status.ForeColor=teal;status.Text=s;}
 public ProviderWindow(){
  Text="ClawPanel   /   自定义 API";Font=new Font("Microsoft YaHei UI",10);BackColor=Color.FromArgb(244,247,250);
  ClientSize=new Size(708,637);StartPosition=FormStartPosition.CenterParent;FormBorderStyle=FormBorderStyle.FixedDialog;MaximizeBox=false;
  var head=Add(new Label{TextAlign=ContentAlignment.MiddleLeft},26,13,405,43,"API 服务商");head.Font=new Font("Microsoft YaHei UI",17,FontStyle.Bold);
  L("本机加密保存    /    手动同步",462,22,225);
  existing=C(26,68,438);B("新增",476,61,95,false,()=>SelectProfile(-1));del=B("删除",581,61,101,false,DeleteProfile);
  L("服务商名称",26,109,300);L("接口协议",355,109,310);
  name=Add(new TextBox{MaxLength=50},26,139,315,30,"");protocol=C(355,139,327);
  protocol.Items.AddRange(new[]{"OpenAI Chat · 兼容中转 / OpenRouter","OpenAI Responses","Anthropic Messages","Google 原生 · 仅测试"});
  L("接口根地址  /  Base URL",26,177,560);url=Add(new TextBox(),26,207,656,30,"");
  info=L("",26,238,657);info.ForeColor=Color.SlateGray;info.Font=new Font("Microsoft YaHei UI",9);
  L("API Key   ·   更改地址或协议后请重新填写",26,267,620);
  key=Add(new TextBox{UseSystemPasswordChar=true},26,297,496,30,"");
  fetch=B("获取模型",534,289,148,false,()=>Request(true));
  L("模型  /  可手动输入",26,334,410);L("推理强度",494,334,190);
  models=C(26,365,452);models.DropDownStyle=ComboBoxStyle.DropDown;
  eff=C(494,365,188);eff.Items.AddRange(new[]{"默认","低","中等","高","最大"});
  probe=B("测试对话",26,412,147,false,()=>Request(false));
  save=B("保存到本机",186,412,157,true,SaveProfile);
  restore=B("撤销同步",356,412,133,false,Undo);
  sync=B("同步并启动 ClawChat",501,412,181,true,Sync);
  status=Add(new Label{TextAlign=ContentAlignment.MiddleLeft},26,462,656,64,"");
  var foot=Add(new Label{TextAlign=ContentAlignment.MiddleLeft},26,531,656,93,
   "同步范围  /  仅 ClawChat 的 DeepSeek Harness 专用配置。请先退出托盘。\r\n每次使用该线路，请从此处启动。密钥由 ClawChat 及其子进程继承。\r\n请仅使用可信服务商。实际请求可能产生费用，工具调用支持取决于上游。");
  foot.ForeColor=Color.SlateGray;foot.Font=new Font("Microsoft YaHei UI",9);
  existing.SelectionChangeCommitted+=delegate{SelectProfile(existing.SelectedIndex-1);};
  protocol.SelectedIndexChanged+=delegate{
   if(!loading){key.Clear();models.Items.Clear();models.Text="";dirty=true;}
   info.Text=protocol.SelectedIndex==3?"示例 https://generativelanguage.googleapis.com/v1beta":protocol.SelectedIndex==2?"填写服务根地址，不含 /v1/messages。":"通常以 /v1 结尾，不要包含 /models 或 /chat/completions。";
   eff.Enabled=protocol.SelectedIndex<2;if(!eff.Enabled)eff.SelectedIndex=0;
   sync.Enabled=protocol.SelectedIndex<3;
  };
  url.TextChanged+=delegate{if(!loading){key.Clear();models.Items.Clear();models.Text="";}};
  foreach(Control c in new Control[]{name,url,key,models,eff})c.TextChanged+=delegate{if(!loading)dirty=true;};
  FormClosing+=delegate(object sender,FormClosingEventArgs e){if(dirty&&!Ask("尚有未保存的修改，确认放弃并关闭？")){e.Cancel=true;return;}cancel.Cancel();};
  Reload(-1);
 }
 void Reload(int pick){
  data=Routes.Load();existing.Items.Clear();existing.Items.Add("＋  新增服务商");
  foreach(var p in data)existing.Items.Add(p.Name);
  dirty=false;SelectProfile(pick);
 }
 void SelectProfile(int i){
  if(dirty&&!Ask("是否放弃未保存的修改？")){existing.SelectedIndex=index+1;return;}
  loading=true;index=i;existing.SelectedIndex=i+1;
  var p=i<0?new Profile{Api=Routes.Types[0],Effort="default"}:data[i];
  name.Text=p.Name;url.Text=p.Url;protocol.SelectedIndex=Array.IndexOf(Routes.Types,p.Api);
  models.Items.Clear();models.Text=p.Model;key.Text=p.Key;eff.SelectedIndex=Array.IndexOf(Routes.Levels,p.Effort);
  dirty=false;loading=false;del.Enabled=i>=0;
  string active=Routes.Active();restore.Enabled=active!=null;
  Say(active==null?"未同步。填写接口和密钥后可获取模型，也可直接输入模型 ID。":"上次同步："+active+"。本机修改需再次同步后才会应用。");
 }
 Profile Read(bool needModel){
  var p=new Profile{Name=name.Text.Trim(),Url=url.Text,Api=Routes.Types[protocol.SelectedIndex],Key=key.Text.Trim(),Model=models.Text.Trim(),Effort=Routes.Levels[eff.SelectedIndex]};
  Routes.Validate(p,needModel);return p;
 }
 void SaveProfile(){
  var p=Read(true);
  if(p.Name.Length==0||p.Name.Length>50||p.Name.Any(Char.IsControl))throw new Exception("请输入服务商名称。");
  if(data.Where((a,i)=>i!=index).Any(a=>a.Name.Equals(p.Name,StringComparison.OrdinalIgnoreCase)))throw new Exception("请使用不同的服务商名称。");
  if(index>=0&&data[index].Name==Routes.Active()&&p.Name!=data[index].Name)throw new Exception("请先撤销同步再改名。");
  var next=data.ToList();if(index<0)next.Add(p);else next[index]=p;
  Routes.Store(data,next);Reload(index<0?next.Count-1:index);Say("已加密保存到本机。尚未更改 ClawChat。");
 }
 void DeleteProfile(){
  if(index<0)return;
  if(data[index].Name==Routes.Active())throw new Exception("请先撤销同步。");
  if(!Ask("从本机删除 "+data[index].Name+" 和已保存的密钥？"))return;
  var next=data.ToList();next.RemoveAt(index);Routes.Store(data,next);Reload(-1);
 }
 async void Request(bool list){
  try{
   var p=Read(!list);
   if(!Ask("将使用此密钥请求 "+p.Url+(list?" 的模型列表。":"，向 "+p.Model+" 发送一次 Reply only OK，可能扣费。")+"\n请确认这是你信任的服务商。"))return;
   foreach(Control c in Controls)if(!(c is Label))c.Enabled=false;
   Say("请求中，最多等待 25 秒…");var watch=Stopwatch.StartNew();
   var ids=await Routes.Request(p,list,cancel.Token);
   if(IsDisposed||cancel.IsCancellationRequested)return;
   if(list){models.Items.Clear();models.Items.AddRange(ids);models.Text=ids.Contains(p.Model)?p.Model:ids[0];Say("获取到 "+ids.Length+" 个模型 · "+watch.ElapsedMilliseconds+" ms。请选择后保存。");}
   else Say("收到有效文本回复 · "+watch.ElapsedMilliseconds+" ms。仅验证文本对话，未测试工具调用。");
  }catch(Exception ex){if(!IsDisposed)Error(ex is System.Net.Http.HttpRequestException||ex is OperationCanceledException?new Exception("连接失败或超时，请检查地址和网络。"):ex);}
  finally{if(!IsDisposed){foreach(Control c in Controls)if(!(c is Label))c.Enabled=true;eff.Enabled=protocol.SelectedIndex<2;sync.Enabled=protocol.SelectedIndex<3;del.Enabled=index>=0;restore.Enabled=Routes.Active()!=null;}}
 }
 void Sync(){
  if(index<0||dirty)throw new Exception("请先保存服务商和模型。");
  var p=data[index];
  if(!Ask("将 "+p.Name+" / "+p.Model+" 同步到 ClawChat 的 DeepSeek Harness 并启动。\n新会话内容可能发送到 "+p.Url+"，ClawChat 和子进程可读取密钥。请确认已退出客户端且信任该线路。"))return;
  Routes.Sync(p,false,true);restore.Enabled=true;Say("专用配置已写入并回读。已请求启动，请新建会话核对实际调用。");
 }
 void Undo(){
  if(!Ask("恢复首次同步前的专用配置？已保存的本机线路不会删除。"))return;
  Routes.Sync(null,true,false);restore.Enabled=false;Say("已恢复首次同步前的配置并回读核对。");
 }
 public static void Open(IWin32Window parent){try{using(var w=new ProviderWindow()){w.ShowDialog(parent);}}finally{LocalCipher.Clear();}}
}


