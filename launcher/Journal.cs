// Compile on Windows with build.ps1. No network or installer is required.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Windows.Forms;

[assembly: AssemblyTitle("都市漫记")]
[assembly: AssemblyProduct("都市漫记")]
[assembly: AssemblyCompany("都市漫记")]
[assembly: AssemblyDescription("都市漫记 · 城市选择")]
[assembly: AssemblyVersion("1.3.0.4")]
[assembly: AssemblyFileVersion("1.3.0.4")]
[assembly: AssemblyInformationalVersion("1.3.0")]

internal sealed class Journal : Form
{
    const int W = 1200, H = 740;
    const string VersionText = "v1.3.0";
    static readonly string Home = AppDomain.CurrentDomain.BaseDirectory;
    static readonly string[] Cities = { "北京海淀", "重庆" };
    static readonly string[] Apps = { "HaidianField.exe", "Chongqing.exe" };
    static readonly string[] Chapters = { "第 一 卷    /    北 京", "第 二 卷    /    重 庆" };
    static readonly string[] Subheads = { "昆明湖畔的长廊，向北连着西山与海坨。", "沿着吊脚楼的灯火，乘索道去南岸。"};
    static readonly string[,] Fast = {
        { "颐和园", "圆明园", "太舞", "海坨山", "钓鱼" },
        { "洪崖洞", "李子坝", "南山", "长江索道", "夜游" }
    };
    static readonly string[,] Routes = {
        { "--summer", "--ruins", "--taiwoo", "--haituo", "--fish" },
        { "--hongya", "--metro", "--peak", "--cable", "--place=洪崖洞码头" }
    };
    static readonly string[] Modes = { "轻量", "均衡", "高清" };
    static readonly string[] Flags = { "--safe", "--balanced", "--high" };
    static readonly Color Deep = Rgb(9,30,36), Panel = Rgb(19,48,53);
    static readonly Color Cream = Rgb(251,246,225), Gold = Rgb(255,206,136);
    static readonly Color Gray = Rgb(172,196,193), Ink = Rgb(20,44,47);
    const string Sans = "Microsoft YaHei UI", TitleFace = "SimSun";
    readonly Bitmap[] pictures = { Resource("beijing.jpg"), Resource("chongqing.jpg") };
    readonly Bitmap mark = Resource("mark.png");
    readonly Dictionary<int,RectangleF> hits = new Dictionary<int,RectangleF>();
    int pick = 0, hot = -1, quality = 1;
    bool starting;
    bool lowMemory;

    [StructLayout(LayoutKind.Sequential)]
    struct MemoryStatus {
        public uint length, load;
        public ulong totalPhysical, freePhysical, totalCommit, freeCommit;
        public ulong totalVirtual, freeVirtual, extended;
    }
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GlobalMemoryStatusEx(ref MemoryStatus info);
    static bool MemoryTight()
    {
        var status = new MemoryStatus();
        status.length = (uint)Marshal.SizeOf(typeof(MemoryStatus));
        // Keep headroom for the first fully shaded frame of the Beijing scene.
        // This only suggests a starting preset. All three choices remain available.
        const ulong MiB = 1024UL * 1024UL;
        return GlobalMemoryStatusEx(ref status) &&
            (status.freeCommit < 16500 * MiB || status.freePhysical < 4800 * MiB);
    }
    void Recommend(bool tight)
    {
        lowMemory = tight;
        quality = tight ? 0 : 1;
    }
    float zoom;
    PointF inset;

    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [STAThread] static int Main(string[] args)
    {
        SetProcessDPIAware();
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        try {
            using (var ui = new Journal()) {
                if (args.Length >= 2 && args[0] == "--preview") {
                    ui.Recommend(args.Length > 3 && args[3] == "light");
                    int width = args.Length > 2 ? Math.Min(3000, Math.Max(760, int.Parse(args[2]))) : W;
                    using (var bmp = new Bitmap(width, (int)Math.Round(width * (double)H / W)))
                    using (var graphic = Graphics.FromImage(bmp)) {
                        ui.Render(graphic, bmp.Size);
                        bmp.Save(args[1], ImageFormat.Png);
                    }
                    if (ui.hits.Count != 17) return 2;
                    for (int city = 0; city < 2; city++) {
                        for (int preset = 0; preset < 3; preset++) {
                            ui.quality = preset;
                            string renderer = city == 0 && preset == 0 ? "--rendering-method mobile " : "";
                            for (int n = -1; n < 5; n++) {
                                ProcessStartInfo start = ui.Info(city,n);
                                string route = n < 0 ? "" : " " + Routes[city,n];
                                if (!File.Exists(start.FileName) || !Directory.Exists(start.WorkingDirectory) ||
                                    start.UseShellExecute || start.Arguments != renderer + "-- " + Flags[preset] + route)
                                    return 3;
                            }
                        }
                        if (!File.Exists(ui.Guide(city))) return 4;
                    }
                    return 0;
                }
                ui.Recommend(MemoryTight());
                Application.Run(ui);
            }
            return 0;
        } catch (Exception err) {
            if (args.Length == 0) MessageBox.Show(err.Message, "都市漫记", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }

    Journal()
    {
        Text = "都市漫记    /    " + VersionText;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        BackColor = Deep;
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.Sizable;
        AutoScaleMode = AutoScaleMode.None;
        DoubleBuffered = true;
        KeyPreview = true;
        MinimumSize = new Size(830,540);
        Rectangle screen = Screen.FromPoint(Cursor.Position).WorkingArea;
        double factor = Math.Min(1.42, Math.Min(screen.Width*.89/W, (screen.Height-70)*.94/H));
        ClientSize = new Size((int)(W*factor), (int)(H*factor));
        ResizeRedraw = true;
        AccessibleName = "都市漫记，左右选择城市，按回车出发";
    }
    protected override void Dispose(bool disposing)
    {
        if (disposing) { mark.Dispose(); foreach (Bitmap b in pictures) b.Dispose(); }
        base.Dispose(disposing);
    }
    static Bitmap Resource(string file)
    {
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream(file))
        using (Image img = Image.FromStream(s))
            return new Bitmap(img);
    }
    static Color Rgb(int r, int g, int b) { return Color.FromArgb(r,g,b); }
    static void Solid(Graphics g, Color c, float x,float y,float w,float h)
    {
        using (var b = new SolidBrush(c)) g.FillRectangle(b,x,y,w,h);
    }
    static GraphicsPath Rounded(RectangleF r,float radius)
    {
        GraphicsPath p = new GraphicsPath();
        float z = 2*radius;
        p.AddArc(r.X,r.Y,z,z,180,90);
        p.AddArc(r.Right-z,r.Y,z,z,270,90);
        p.AddArc(r.Right-z,r.Bottom-z,z,z,0,90);
        p.AddArc(r.X,r.Bottom-z,z,z,90,90);
        p.CloseFigure();
        return p;
    }
    static void Slab(Graphics g, Color c,RectangleF r,float radius)
    {
        using (GraphicsPath p = Rounded(r,radius))
        using (var br = new SolidBrush(c)) g.FillPath(br,p);
    }
    static void Label(Graphics g,string s,float x,float y,float width,float height,float size,Color c,
        bool bold=false,StringAlignment a=StringAlignment.Near,string face=Sans)
    {
        using (var f = new Font(face,size,bold ? FontStyle.Bold : FontStyle.Regular, GraphicsUnit.Pixel))
        using (var ink = new SolidBrush(c))
        using (StringFormat fmt = new StringFormat()) {
            fmt.Alignment=a;
            fmt.LineAlignment=StringAlignment.Center;
            fmt.FormatFlags=StringFormatFlags.NoWrap;
            fmt.Trimming=StringTrimming.EllipsisCharacter;
            g.DrawString(s,f,ink,new RectangleF(x,y,width,height),fmt);
        }
    }
    static void Gradient(Graphics g,RectangleF r,Color top,Color bottom)
    {
        using (var brush = new LinearGradientBrush(r,top,bottom,LinearGradientMode.Vertical))
            g.FillRectangle(brush,r);
    }
    protected override void OnPaint(PaintEventArgs ev)
    {
        Render(ev.Graphics,ClientSize);
    }
    void Render(Graphics g,Size target)
    {
        g.Clear(Deep);
        zoom = Math.Min(target.Width/(float)W,target.Height/(float)H);
        if (zoom <= 0) return;
        inset = new PointF((target.Width-W*zoom)/2,(target.Height-H*zoom)/2);
        g.TranslateTransform(inset.X,inset.Y);
        g.ScaleTransform(zoom,zoom);
        g.SmoothingMode=SmoothingMode.AntiAlias;
        g.InterpolationMode=InterpolationMode.HighQualityBicubic;
        g.PixelOffsetMode=PixelOffsetMode.HighQuality;
        g.TextRenderingHint=TextRenderingHint.AntiAliasGridFit;
        hits.Clear();
        g.DrawImage(mark,47,23,72,72);
        Label(g,"都市漫记",134,23,242,47,37,Cream,true,StringAlignment.Near,TitleFace);
        Label(g,"C I T Y    J O U R N A L",137,67,245,24,13,Gold,true);
        Label(g,"选择一座城，开始漫游",716,lowMemory?21:36,431,46,23,Cream,false,StringAlignment.Far,TitleFace);
        if (lowMemory)
            Label(g,"当前可用内存较少，建议轻量画质",690,66,457,28,15,Gold,false,StringAlignment.Far);
        DrawCity(g,0,49);
        DrawCity(g,1,613);
        Solid(g,Color.FromArgb(51,Gray),50,630,1100,1);
        Label(g,"画质",49,655,68,45,18,Gray,true);
        for(int j=0;j<3;j++) {
            int id=50+j;
            var rect=new RectangleF(116+j*90,655,82,45);
            hits[id]=rect;
            Slab(g,quality==j?Gold:(hot==id?Rgb(42,84,85):Panel),rect,8);
            Label(g,Modes[j],rect.X,rect.Y,rect.Width,rect.Height,17,quality==j?Ink:Cream,true,StringAlignment.Center);
        }
        Label(g,"左右键选城市     /     回车出发     /     Esc 退出",442,655,567,45,16,Gray);
        Label(g,VersionText,1016,655,134,45,17,Gold,true,StringAlignment.Far);
    }

    void DrawCity(Graphics g,int city,int x)
    {
        var rect = new RectangleF(x,121,538,377);
        bool active = pick==city;
        hits[city]=rect;
        var save=g.Save();
        using(GraphicsPath path=Rounded(rect,17)) g.SetClip(path);
        var img=pictures[city];
        float scale=Math.Max(rect.Width/img.Width,rect.Height/img.Height);
        float wide=img.Width*scale, height=img.Height*scale;
        g.DrawImage(img,x-(wide-rect.Width)*(city==0?.53f:.58f),rect.Y,wide,height);
        Color clear=Color.FromArgb(0,Deep);
        Gradient(g,new RectangleF(x,120,538,143),Color.FromArgb(166,Deep),clear);
        Gradient(g,new RectangleF(x,239,538,260),clear,Color.FromArgb(250,Deep));
        if (!active) Solid(g,Color.FromArgb(27,Deep),x,121,538,377);
        Label(g,Chapters[city],x+27,139,450,38,16,Cream,true);
        Label(g,Cities[city],x+21,317,440,84,61,Cream,true,StringAlignment.Near,TitleFace);
        Label(g,Subheads[city],x+26,394,505,34,19,Cream);
        var button=new RectangleF(x+29,441,135,39);
        Slab(g,active?Gold:Color.FromArgb(233,Cream),button,6);
        Label(g,starting && active?"正在启动":"进入城市",x+32,440,129,40,18,Ink,true,StringAlignment.Center);
        Label(g,city==0?"B E I J I N G":"C H O N G Q I N G",x+222,442,286,35,14,Cream,true,StringAlignment.Far);
        g.Restore(save);
        if (active) {
            using (var pen=new Pen(Gold,2.4f))
            using (GraphicsPath p=Rounded(rect,17)) g.DrawPath(pen,p);
        }
        Label(g,"从这里出发",x+1,511,190,34,15,Gray);
        var book=new RectangleF(x+420,508,118,40);
        int link=20+city;
        hits[link]=book;
        Label(g,"漫游手册",book.X,book.Y,book.Width-4,book.Height,16,hot==link?Cream:Gold,true,StringAlignment.Far);
        for (int n=0;n<5;n++){
            int id=30+city*5+n;
            var chip=new RectangleF(x+n*109,552,101,46);
            hits[id]=chip;
            Slab(g,hot==id?Gold:Panel,chip,8);
            Label(g,Fast[city,n],chip.X,chip.Y,chip.Width,chip.Height,17,hot==id?Ink:Cream,false,StringAlignment.Center);
        }
    }
    int Hit(Point location)
    {
        if (zoom<=0) return -1;
        foreach(var item in hits)
            if(item.Value.Contains((location.X-inset.X)/zoom,(location.Y-inset.Y)/zoom)) return item.Key;
        return -1;
    }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        base.OnMouseMove(e);
        int id=Hit(e.Location);
        if (id==hot) return;
        hot=id;
        if (hot==0||hot==1) pick=hot;
        if (hot>=30 && hot<40) pick=(hot-30)/5;
        Cursor=hot<0?Cursors.Default:Cursors.Hand;
        Invalidate();
    }
    protected override void OnMouseLeave(EventArgs e)
    {
        hot=-1;
        Invalidate();
        base.OnMouseLeave(e);
    }
    protected override void OnMouseClick(MouseEventArgs e)
    {
        if (e.Button!=MouseButtons.Left || starting) return;
        int id=Hit(e.Location);
        if (id==0||id==1) Launch(id,-1);
        else if (id==20||id==21) Book(id-20);
        else if (id>=30 && id<40) Launch((id-30)/5,(id-30)%5);
        else if (id>=50 && id<=52) { quality=id-50; Invalidate(); }
    }
    protected override bool ProcessCmdKey(ref Message m, Keys k)
    {
        if (starting) return true;
        switch(k){
            case Keys.Escape:Close();return true;
            case Keys.Left:case Keys.D1:pick=0;break;
            case Keys.Right:case Keys.D2:pick=1;break;
            case Keys.Tab:pick=1-pick;break;
            case Keys.F2:quality=(quality+1)%3;break;
            case Keys.Enter:case Keys.Space:Launch(pick,-1);return true;
            case Keys.F1:Book(pick);return true;
            default:return base.ProcessCmdKey(ref m,k);
        }
        hot=-1;
        Invalidate();
        return true;
    }
    string Guide(int city)
    {
        return Path.Combine(Home,Cities[city],"漫游手册.html");
    }
    void Book(int city)
    {
        try {
            string name=Guide(city);
            if (!File.Exists(name)) throw new FileNotFoundException("请将游戏完整解压后再查看手册。");
            Process.Start(new ProcessStartInfo(name) { UseShellExecute=true });
        } catch (Exception e) { MessageBox.Show(this,e.Message,"漫游手册"); }
    }
    ProcessStartInfo Info(int city,int stop)
    {
        string folder=Path.Combine(Home,Cities[city]);
        string arg=(city==0 && quality==0 ? "--rendering-method mobile " : "")+"-- "+Flags[quality];
        if (stop>=0) arg+=" "+Routes[city,stop];
        return new ProcessStartInfo(Path.Combine(folder,Apps[city]),arg) {
            WorkingDirectory=folder, UseShellExecute=false, WindowStyle=ProcessWindowStyle.Normal
        };
    }
    void Launch(int city,int stop)
    {
        if(starting)return;
        try {
            pick=city;
            ProcessStartInfo start=Info(city,stop);
            if(!File.Exists(start.FileName))
                throw new FileNotFoundException("找不到 "+Cities[city]+" 游戏文件。请将压缩包完整解压后再试。");
            starting=true;
            UseWaitCursor=true;
            Refresh();
            using (var child=Process.Start(start)) {
                if(child==null) throw new InvalidOperationException("无法启动，请打开游戏目录直接运行。");
            }
            Close();
        } catch (Exception e) {
            starting=false;
            UseWaitCursor=false;
            Invalidate();
            MessageBox.Show(this,e.Message,"都市漫记",MessageBoxButtons.OK,MessageBoxIcon.Warning);
        }
    }
}
