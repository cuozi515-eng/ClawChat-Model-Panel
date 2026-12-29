using System;
using System.IO;
class Mock {
 static int Main(string[] a){
  if(a[0]=="models"){
   if(File.Exists("fail")){Console.Error.WriteLine("not logged in");return 1;}
   Console.WriteLine("Available models:"+Environment.NewLine+"  1. Gemini Demo (Low)  |  default"+Environment.NewLine+"  2. Gemini Demo (High)"+Environment.NewLine+"  3. Claude Demo (current)");return 0;
  }
  File.WriteAllLines("launch.txt",a);return 0;
 }
}
