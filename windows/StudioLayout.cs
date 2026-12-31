namespace LiveWallpaper;

internal sealed partial class Studio : Form
{
    private static readonly Color Night = Color.FromArgb(11,17,32);
    private static readonly Color Mint = Color.FromArgb(113,231,207);
    private static readonly Color Muted = Color.FromArgb(177,191,210);
    private static string T(string key) => Assets.Text(key);

    private readonly Button browse = ActionButton("choose");
    private readonly Button sample = ActionButton("sample.button");
    private readonly Button previous = ActionButton("previous");
    private readonly Button prompt = ActionButton("prompt");
    private readonly Button apply = ActionButton("apply",true);
    private readonly Button stop = ActionButton("stop");
    private readonly Button cancel = ActionButton("cancel");
    private readonly Label filename = Caption("",13,Color.White,true);
    private readonly Label status = Caption("preview",10,Muted);
    private readonly Panel scene = new() { Dock=DockStyle.Fill, BackColor=Color.FromArgb(9,25,57), Margin=new Padding(0,14,0,14) };
    private readonly Label hint = Caption("preview.loading",11,Muted);

    private static Button ActionButton(string caption, bool primary = false) => new()
    {
        Text = T(caption), FlatStyle = FlatStyle.Flat, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink,
        Padding = new Padding(10,5,10,5), ForeColor = primary ? Night : Color.White,
        BackColor = primary ? Mint : Color.FromArgb(34,47,72), Cursor = Cursors.Hand,
        Margin = new Padding(4,0,0,0), FlatAppearance = { BorderSize = 0 },
        UseVisualStyleBackColor = false, Anchor = AnchorStyles.Right
    };

    private static Label Caption(string key, float points, Color color, bool bold=false) => new()
    {
        Text = key == "" ? "" : T(key), ForeColor = color, AutoEllipsis=true, Dock=DockStyle.Fill,
        TextAlign=ContentAlignment.MiddleLeft, UseMnemonic = false,
        Font=new Font("Segoe UI",points,bold?FontStyle.Bold:FontStyle.Regular), Margin=Padding.Empty
    };

    private static TableLayoutPanel Row(params Control[] controls)
    {
        var row = new TableLayoutPanel { ColumnCount=controls.Length, RowCount=1, Dock=DockStyle.Fill, Margin=Padding.Empty };
        row.RowStyles.Add(new RowStyle(SizeType.Percent,100));
        for (int i=0;i<controls.Length;i++)
        {
            row.ColumnStyles.Add(i==0 ? new ColumnStyle(SizeType.Percent,100) : new ColumnStyle(SizeType.AutoSize));
            row.Controls.Add(controls[i],i,0);
        }
        return row;
    }

    private static TableLayoutPanel Pair(Control top,Control bottom)
    {
        var pair = new TableLayoutPanel { ColumnCount=1, RowCount=2, Dock=DockStyle.Fill, Margin=Padding.Empty };
        pair.RowStyles.Add(new RowStyle(SizeType.Percent,56));
        pair.RowStyles.Add(new RowStyle(SizeType.Percent,44));
        pair.Controls.Add(top,0,0); pair.Controls.Add(bottom,0,1);
        return pair;
    }

    private void BuildLayout()
    {
        SuspendLayout();
        Text = T("title");
        StartPosition = FormStartPosition.CenterScreen;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        BackColor = Night;
        ForeColor = Color.White;
        Font = new Font("Segoe UI",10);
        AutoScaleDimensions = new SizeF(96,96);
        AutoScaleMode = AutoScaleMode.Dpi;
        MinimumSize = new Size(620,480);
        ClientSize = new Size(744,640);
        var content = new TableLayoutPanel {
            Dock=DockStyle.Fill, Padding=new Padding(22,14,22,12), ColumnCount=1, RowCount=5
        };
        content.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));
        foreach (var size in new[] {60,0,62,58,50})
            content.RowStyles.Add(size==0?new RowStyle(SizeType.Percent,100):new RowStyle(SizeType.Absolute,size));
        content.Controls.Add(Row(Pair(Caption("title",16,Color.White,true), Caption("tagline",10,Muted)), browse),0,0);
        hint.TextAlign=ContentAlignment.MiddleCenter;
        scene.Controls.Add(hint);
        content.Controls.Add(scene,0,1);
        content.Controls.Add(Row(Pair(filename,status),cancel,stop,apply),0,2);
        prompt.ForeColor = Mint;
        content.Controls.Add(Row(new Panel(),sample,previous,prompt),0,3);
        content.Controls.Add(Caption("privacy",9,Muted),0,4);
        Controls.Add(content);
        ResumeLayout(true);
    }
}
