using System;
using System.IO;
using System.Reflection;
using System.Windows.Forms;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
[assembly:AssemblyVersion("5.0.0.0")]
[assembly:AssemblyTitle("ClawPanel")]
class ClawPanel {
 [STAThread] static int Main(string[] args){
  try {
#if CLI
   Console.OutputEncoding=new System.Text.UTF8Encoding(false);
#endif
   using(var input=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("Panel.ps1")))
   using(var run=RunspaceFactory.CreateRunspace()){
    run.ApartmentState=System.Threading.ApartmentState.STA;
    run.ThreadOptions=PSThreadOptions.UseCurrentThread;
    run.Open();
    using(var host=PowerShell.Create()){
     host.Runspace=run;
#if CLI
     run.SessionStateProxy.SetVariable("terminalMode",true);
     run.SessionStateProxy.SetVariable("cliArgs",args);
#endif
     host.AddScript(input.ReadToEnd(),false).Invoke();
     if(host.HadErrors) throw new Exception(host.Streams.Error[0].ToString());
    }
   }
   return 0;
  }catch(Exception e){
#if CLI
   Console.Error.WriteLine(e.Message);
#else
   MessageBox.Show(e.Message,"ClawPanel");
#endif
   return 1;
  }
 }
}
