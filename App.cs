using System;
using System.IO;
using System.Reflection;
using System.Windows.Forms;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
[assembly:AssemblyVersion("4.0.0.0")]
[assembly:AssemblyTitle("ClawPanel")]
class ClawPanel {
 [STAThread] static int Main(){
  try {
   using(var input=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("Panel.ps1")))
   using(var run=RunspaceFactory.CreateRunspace()){
    run.ApartmentState=System.Threading.ApartmentState.STA;
    run.ThreadOptions=PSThreadOptions.UseCurrentThread;
    run.Open();
    using(var host=PowerShell.Create()){
     host.Runspace=run;
     host.AddScript(input.ReadToEnd(),false).Invoke();
    }
   }
   return 0;
  }catch(Exception e){MessageBox.Show(e.Message,"ClawPanel");return 1;}
 }
}
