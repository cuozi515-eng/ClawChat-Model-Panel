using System;
using System.Windows.Forms;
using System.Security.Cryptography;
using System.Drawing;
using System.Linq;
using System.Text;
using System.IO;
internal static class LocalCipher {
 static byte[] prefix=Encoding.ASCII.GetBytes("ClawPanel-v6-password:");
 static string pass;
 public static void Clear(){pass=null;}
 static string Prompt(bool create){
  if(pass!=null)return pass;
  using(var f=new Form{Text="ClawPanel · 密码保险库",StartPosition=FormStartPosition.CenterScreen,ClientSize=new Size(465,240),FormBorderStyle=FormBorderStyle.FixedDialog,Font=new Font("Microsoft YaHei UI",10)}){
   var label=new Label{Text=create?"Windows 账户加密不可用。请设置至少 12 位的独立密码并再次输入。遗忘密码将无法解密服务商和备份。":"请输入本机服务商保险库密码。",Left=20,Top=18,Width=425,Height=65};
   var one=new TextBox{Left=20,Top=86,Width=420,UseSystemPasswordChar=true};
   var two=new TextBox{Left=20,Top=125,Width=420,UseSystemPasswordChar=true,Visible=create};
   var ok=new Button{Text=create?"创建保险库":"解锁",DialogResult=DialogResult.OK,Left=240,Top=176,Width=100,Height=40};
   var no=new Button{Text="取消",DialogResult=DialogResult.Cancel,Left=350,Top=176,Width=90,Height=40};
   f.Controls.AddRange(new Control[]{label,one,two,ok,no});f.AcceptButton=ok;f.CancelButton=no;
   if(f.ShowDialog()!=DialogResult.OK)throw new Exception("未解锁，操作已取消。");
   if(one.Text.Length<12||(create&&one.Text!=two.Text))throw new Exception("密码长度不足或两次输入不一致。");
   return pass=one.Text;
  }
 }
 static byte[] Derive(string password,byte[] salt){
  using(var k=new Rfc2898DeriveBytes(password,salt,600000,HashAlgorithmName.SHA256))return k.GetBytes(32);
 }
 static byte[] Key(byte[] master,string purpose){using(var h=new HMACSHA256(master))return h.ComputeHash(Encoding.ASCII.GetBytes(purpose));}
 static byte[] Tag(byte[] master,byte[] input){using(var h=new HMACSHA256(Key(master,"auth")))return h.ComputeHash(input);}
 public static byte[] Seal(byte[] bytes){
  if(pass==null)try{return ProtectedData.Protect(bytes,null,DataProtectionScope.CurrentUser);}catch(CryptographicException){}
  byte[] salt=new byte[16];using(var r=RandomNumberGenerator.Create())r.GetBytes(salt);
  var master=Derive(Prompt(true),salt);
  using(var aes=Aes.Create()){
   aes.Key=Key(master,"encryption");aes.GenerateIV();
   using(var enc=aes.CreateEncryptor()){
    var body=prefix.Concat(salt).Concat(aes.IV).Concat(enc.TransformFinalBlock(bytes,0,bytes.Length)).ToArray();
    return body.Concat(Tag(master,body)).ToArray();
   }
  }
 }
 public static byte[] Open(byte[] data){
  if(!data.Take(prefix.Length).SequenceEqual(prefix))return ProtectedData.Unprotect(data,null,DataProtectionScope.CurrentUser);
  if(data.Length<prefix.Length+80)throw new Exception("保险库不完整。");
  var master=Derive(Prompt(false),data.Skip(prefix.Length).Take(16).ToArray());
  var tag=Tag(master,data.Take(data.Length-32).ToArray());
  int bad=0;for(int i=0;i<32;i++)bad|=tag[i]^data[data.Length-32+i];
  if(bad!=0){Clear();throw new Exception("密码错误或保险库已损坏。");}
  using(var aes=Aes.Create()){
   aes.Key=Key(master,"encryption");aes.IV=data.Skip(prefix.Length+16).Take(16).ToArray();
   using(var dec=aes.CreateDecryptor())return dec.TransformFinalBlock(data,prefix.Length+32,data.Length-prefix.Length-64);
  }
 }
}
