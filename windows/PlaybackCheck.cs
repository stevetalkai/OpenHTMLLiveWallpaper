using LiveWallpaper.Platform;

namespace LiveWallpaper;

// Opt-in integration test for a real Windows session. Never touches user settings or files.
internal static class PlaybackCheck
{
    internal static int Run(bool shellCheck)
    {
        string root=Directory.CreateTempSubdirectory("html-wallpaper-test-").FullName;
        Player.ProfilePath=Path.Combine(root,"profile");
        int result=10;
        using var form=new Form { ClientSize=new Size(600,340), StartPosition=FormStartPosition.CenterScreen, Text=Assets.Text("title") };
        using var player=new Player();
        form.Controls.Add(player);
        form.Shown+=async (_,_) =>
        {
            try {
                var item=Wallpaper.Example();
                var path=Path.Combine(root,"wallpaper.html");
                File.WriteAllText(path,item.Html);
                var import=Wallpaper.Read(path);
                var library=new Library(root);
                library.Open();
                library.Apply(import);
                File.Delete(path);
                library.Open();
                if (!library.Playing || library.Last()!=import || !Assets.Prompt.Contains("wallpaper.html"))
                    throw new InvalidDataException();

                result=11;
                await player.LoadAsync(library.Last());
                result=12;
                await Task.Delay(600);
                var first=await Capture(player);
                await Task.Delay(900);
                var second=await Capture(player);
                if (first.Length<1500 || first.SequenceEqual(second)) throw new InvalidDataException();
                result=13;
                player.Pause(true);
                await Task.Delay(600);
                var still=await Capture(player);
                await Task.Delay(550);
                var again=await Capture(player);
                if (!still.SequenceEqual(again)) throw new InvalidDataException();

                result=17;
                var scene=Path.Combine(root,"夕阳");
                Directory.CreateDirectory(Path.Combine(scene,"css"));
                File.WriteAllText(Path.Combine(scene,"index.html"),"""
                    <!doctype html><link rel="stylesheet" href="css/style.css">
                    <body><img id="art" src="湖.svg"><script src="run.js"></script></body>
                    """);
                File.WriteAllText(Path.Combine(scene,"湖.svg"),"""
                    <svg xmlns="http://www.w3.org/2000/svg" width="35" height="20"><circle r="15" fill="red"/></svg>
                    """);
                File.WriteAllText(Path.Combine(scene,"css","style.css"),"body{color:rgb(1, 2, 3);background:url('../湖.svg')}");
                File.WriteAllText(Path.Combine(scene,"run.js"),"""
                    window.addEventListener('load',()=>{
                      const s=getComputedStyle(document.body);
                      if(s.color!=='rgb(1, 2, 3)' || !s.backgroundImage.includes('blob:') ||
                         document.getElementById('art').naturalWidth!==35) throw Error('missing asset');
                    })
                    """);
                var archive=Path.Combine(root,"scene.zip");
                System.IO.Compression.ZipFile.CreateFromDirectory(scene,archive,System.IO.Compression.CompressionLevel.Optimal,true);
                var items=new[]{Wallpaper.Read(scene),Wallpaper.Read(archive)};
                Directory.Delete(scene,true);
                File.Delete(archive);
                player.Pause(false);
                foreach(var loaded in items) {
                    library.Apply(loaded);
                    library.Open();
                    if(library.Last()!=loaded) throw new InvalidDataException();
                    await player.LoadAsync(library.Last());
                }
                result=14;
                bool blocked=false;
                try { await player.LoadAsync(new Wallpaper("missing.html","<img src='missing.jpg'>")); }
                catch(InvalidDataException) { blocked=true; }
                if (!blocked) throw new InvalidDataException();
                if (shellCheck) {
                    result=15;
                    if (NativeMethods.FindWindow("Progman",null)==0) throw new InvalidOperationException();
                    result=16;
                    using var desktop=new Desktop();
                    await desktop.ReplaceAsync(import,()=>{});
                    await Task.Delay(1000);
                    if (!desktop.Healthy) throw new InvalidOperationException();
                    desktop.Stop();
                }
                result=0;
            }
            catch (Exception e) { Console.Error.WriteLine(e.GetType().Name); }
            finally { form.Close(); }
        };
        Application.Run(form);
        try { Directory.Delete(root,true); } catch (IOException) {} catch (UnauthorizedAccessException) {}
        return result;
    }

    private static async Task<byte[]> Capture(Player player)
    {
        using var bytes=new MemoryStream();
        await player.CoreWebView2.CapturePreviewAsync(Microsoft.Web.WebView2.Core.CoreWebView2CapturePreviewImageFormat.Png,bytes);
        return bytes.ToArray();
    }
}
