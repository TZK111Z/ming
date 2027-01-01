using System;
using System.IO;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
using System.Media;

[ComImport,Guid("1CB9AD4C-DBFA-4c32-B178-C2F568A703B2"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface Audio {
 void Initialize(int mode,uint flags,long buffer,long period,ref Fmt fmt,IntPtr session);
 void GetBufferSize(out uint n); void GetStreamLatency(out long latency); void GetCurrentPadding(out uint n);
 void IsFormatSupported();void GetMixFormat();void GetDevicePeriod();
 void Start();void Stop();void Reset();void SetEventHandle(IntPtr ev);
 void GetService(ref Guid guid,[MarshalAs(UnmanagedType.IUnknown)]out object o);
}
[ComImport,Guid("C8ADBD64-E71E-48a0-A4DE-185C395CD317"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface Capture{
 void GetBuffer(out IntPtr p,out uint n,out uint flags,IntPtr pos,IntPtr qpc);
 void ReleaseBuffer(uint n);
 void GetNextPacketSize(out uint n);
}
[StructLayout(LayoutKind.Sequential,Pack=2)]struct Fmt{public ushort tag,channels;public int hz,bytes;public ushort align,bits,extra;}
[StructLayout(LayoutKind.Explicit,Size=24)]struct Variant{
 [FieldOffset(0)]public ushort type;
 [FieldOffset(8)]public uint len;
 [FieldOffset(16)]public IntPtr data;
}
[ComImport,Guid("72A22D78-CDE4-431D-B8CC-843A71199B6D"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface Operation {void GetActivateResult(out int hr,[MarshalAs(UnmanagedType.IUnknown)]out object obj);}
[ComVisible(true),Guid("41D949AB-9862-444A-80F6-C261334DA5EB"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface Callback {[PreserveSig]int ActivateCompleted(Operation op);}
[ComVisible(true),Guid("94EA2B94-E9CC-49E0-C0FF-EE64CA8F5B90"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface Agile {}
[ComVisible(true),ClassInterface(ClassInterfaceType.None)]
public class Receiver:Callback,Agile {
 [DllImport("Mmdevapi.dll",CharSet=CharSet.Unicode,ExactSpelling=true)]
 static extern int ActivateAudioInterfaceAsync(string name,ref Guid iid,ref Variant param,Callback cb,out Operation op);
 ManualResetEvent ready=new ManualResetEvent(false);
 object instance;int status=-1;
 public int ActivateCompleted(Operation op){
  try{op.GetActivateResult(out status,out instance);}catch(Exception e){status=e.HResult;}finally{ready.Set();}
  return 0;
 }
 internal Audio Open(int pid){
  Variant v=new Variant{type=65,len=12,data=Marshal.AllocCoTaskMem(12)};
  try{
   Marshal.Copy(new int[]{1,pid,0},0,v.data,3);
   Operation op;Guid id=typeof(Audio).GUID;
   Marshal.ThrowExceptionForHR(ActivateAudioInterfaceAsync(@"VAD\Process_Loopback",ref id,ref v,this,out op));
   if(!ready.WaitOne(6000))throw new TimeoutException("Activation timeout");
   GC.KeepAlive(op);Marshal.ThrowExceptionForHR(status);
   Audio a=(Audio)instance;
   Fmt f=new Fmt{tag=1,channels=2,hz=48000,bytes=192000,align=4,bits=16};
   a.Initialize(0,0x20000,1000000,0,ref f,IntPtr.Zero);
   return a;
  }finally{Marshal.FreeCoTaskMem(v.data);}
 }
}
class App {
 static Capture Begin(Audio a){
  Guid g=typeof(Capture).GUID;object o;a.GetService(ref g,out o);
  Capture c=(Capture)o;a.Start();return c;
 }
 static void Self(){
  Audio a=new Receiver().Open(Process.GetCurrentProcess().Id);Capture c=Begin(a);
  Thread.Sleep(250);uint n;c.GetNextPacketSize(out n);a.Stop();
  Console.WriteLine("Process audio initialized. Frames ready: "+n);
 }
 [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd,out int pid);
 static bool Focus(int pid){int n;GetWindowThreadProcessId(GetForegroundWindow(),out n);return pid==n;}
 static SoundPlayer Load(int level){
  byte[] b=File.ReadAllBytes("call.wav");
  if(b.Length!=133962 || BitConverter.ToInt32(b,24)!=24000 || BitConverter.ToInt16(b,34)!=16)throw new Exception("Unexpected voice");
  for(int i=44;i<b.Length;i+=2){
   short n=(short)(BitConverter.ToInt16(b,i)*level/100);
   b[i]=(byte)n;b[i+1]=(byte)(n>>8);
  }
  SoundPlayer sp=new SoundPlayer(new MemoryStream(b));sp.Load();return sp;
 }
 static void Listen(Process child,Process game,SoundPlayer voice){
  Audio a=new Receiver().Open(game.Id); Capture c=Begin(a);
  try{
   Ear ear=new Ear();
   ear.callback=delegate{
    if(!game.HasExited&&Focus(game.Id)){
     voice.Play();Console.WriteLine("[R12O2G] Call "+ear.count+"   "+DateTime.Now.ToString("HH:mm:ss"));
    }
   };
   Console.WriteLine("[R12O2G] READY - Nightreign audio only. No microphone.");
   short[] block=new short[96000];bool on=false,signal=false;
   while(!game.HasExited&&!child.HasExited){
    bool active=Focus(game.Id);
    if(active!=on){ear.Clear();if(!active)voice.Stop();on=active;}
    uint n;c.GetNextPacketSize(out n);
    if(n==0){Thread.Sleep(6);continue;}
    IntPtr p;uint size,flags;
    c.GetBuffer(out p,out size,out flags,IntPtr.Zero,IntPtr.Zero);
    if(size==0){Thread.Sleep(3);continue;}
    bool copy=on && (flags&2)==0 && p!=IntPtr.Zero;
    try{
     if(copy)Marshal.Copy(p,block,0,checked((int)size*2));
    }finally{c.ReleaseBuffer(size);}
    if(!copy){ear.Clear();continue;}
    if((flags&1)!=0)ear.Clear();
    if(!signal)for(int j=0;j<2*size;j++)if(Math.Abs((int)block[j])>64){signal=true;Console.WriteLine("[R12O2G] SIGNAL");break;}
    ear.Feed(block,(int)size);
   }
  }finally{a.Stop();voice.Stop();}
 }
 static int Run(int level){
  string dir=Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,@"..\Dragon-V0.3-R12O2C"));
  if(!File.Exists(Path.Combine(dir,"Start-R12O2C.cmd")))throw new Exception("Missing R12O2C");
  if(Process.GetProcessesByName("nightreign").Length!=0)throw new Exception("Exit Nightreign before starting.");
  using(SoundPlayer sp=Load(level)){
   ProcessStartInfo info=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,"cmd.exe"),"/d /c Start-R12O2C.cmd");
   info.UseShellExecute=false;info.WorkingDirectory=dir;
   using(Process child=Process.Start(info)){
    try{
     while(!child.WaitForExit(300)){
      Process[] games=Process.GetProcessesByName("nightreign");
      if(games.Length==0)continue;
      if(games.Length!=1)throw new Exception("Multiple games. Voice off.");
      using(Process game=games[0]){if(!game.HasExited)Listen(child,game,sp);}
      break;
     }
    }catch(Exception e){Console.Error.WriteLine("[R12O2G] Voice offline. Keep window open. "+e.Message);}
    child.WaitForExit();return child.ExitCode;
   }
  }
 }


 [MTAThread]static int Main(string[] args){
  try{
   if(args.Length==2 && args[0]=="--run"){int level=int.Parse(args[1]);if(level<1||level>100)return 2;return Run(level);}
   if(args.Length==1&&args[0]=="--self"){using(SoundPlayer sp=Load(32)){Self();}return 0;}
   if(args.Length==1 && args[0]=="--replay")return Ear.Test();return 2;
  }catch(Exception e){Console.Error.WriteLine(e.ToString());return 1;}
 }
}
class Ear{
 const int N=1680;
 float[] ring=new float[N*2], templ=new float[N], no1=new float[N],no2=new float[N],no3=new float[N],no4=new float[N];
 double energy,prev,hi,sm1,sm2,sm3;int div,index,total,wait;public double peak;public int count;
 public Action callback;
 float Filter(double raw){
  hi=.96*hi+raw-prev;prev=raw;
  sm1+=.40*(hi-sm1);sm2+=.40*(sm1-sm2);sm3+=.40*(sm2-sm3);
  return (float)(hi*.03+.97*sm3);
 }
 void Ref(BinaryReader r,float[] t){
  double norm=0;
  for(int i=0;i<N;i++){
   float v=0;
   for(int j=0;j<4;j++)v=Filter((r.ReadInt16()+r.ReadInt16())/65536.0);
   norm+=v*v;t[i]=v;
  }
  for(int i=0;i<N;i++)t[i]/=(float)Math.Sqrt(norm);
  prev=hi=sm1=sm2=sm3=0;
 }
 public Ear(){
  using(BinaryReader r=new BinaryReader(File.OpenRead("cue.bin"))){Ref(r,templ);Ref(r,no1);Ref(r,no2);Ref(r,no3);Ref(r,no4);}
 }
 public void Clear(){
  energy=prev=hi=sm1=sm2=sm3=0;index=div=0;Array.Clear(ring,0,ring.Length);
 }
 public void Feed(short[] buf,int frames){
  for(int j=0;j<frames;j++){
   float v=Filter((buf[2*j]+buf[2*j+1])/65536.0);
   if(++div<4)continue;div=0;total++;
   double a=ring[index];energy+=(double)v*v-a*a;
   ring[index]=ring[index+N]=v;
   if(++index==N)index=0;
   if(wait>0){wait--;continue;}
   if(energy<1e-5)continue;
   double norm=Math.Sqrt(energy),s=0;
   for(int i=0;i<N;i+=8)s+=ring[index+i]*templ[i];
   if(s*8<.26*norm)continue;
   s=0;
   for(int i=0;i<N;i++)s+=ring[index+i]*templ[i];
   s/=norm;if(s>peak)peak=s;
   if(s<.565)continue;
   double bad=0;
   for(int offset=-3;offset<=3;offset++){
    double q=0,r=0,h=0,k=0;
    for(int i=3;i<N-3;i++){double t=ring[index+i+offset];q+=t*no1[i];r+=t*no2[i];h+=t*no3[i];k+=t*no4[i];}
    bad=Math.Max(bad,Math.Max(Math.Max(k,h),Math.Max(q,r))/norm);
   }
   if(bad>s-.035)continue;
   wait=12000*3;count++;
   if(callback!=null)callback();
   else Console.Write(" "+(total/12000.0).ToString("F3")+"s/"+s.ToString("F2"));
  }
 }
 public static int Test(){
  int[] counts={3,0,2,0,0,2};
  int id=0;bool ok=true;
  foreach(string path in new string[]{"A","B","C","D","self","quiet"}){
   for(int shift=0;shift<4;shift++){Ear e=new Ear();e.div=shift;Console.Write(path);
   byte[] b=File.ReadAllBytes("../"+path+".pcm");short[] z=new short[b.Length/2];
   Buffer.BlockCopy(b,0,z,0,b.Length);e.Feed(z,z.Length/2);
   Console.WriteLine(" peak {0:F3}, count {1}",e.peak,e.count);ok&=e.count==counts[id];}id++;
  }
  return ok?0:1;
 }
}
