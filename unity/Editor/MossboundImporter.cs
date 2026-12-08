// Mossbound Ruins — Unity editor importer.
// Reads atlas.json + animations.json from the pack and slices atlas.png into
// one sprite per frame (point filtering, no compression), then builds an
// AnimationClip per animation from animations.json.
//
// How to use (Unity 2021.3 LTS or newer, any 2D project):
//   1. Copy this whole unity/ folder into your project's Assets/ folder.
//   2. Copy atlas.png, atlas.json and animations.json from the pack into
//      Assets/MossboundRuins/ (create that folder).
//   3. Menu: Tools > Mossbound Ruins > Import pack.
//
// Honest note: this script ships with the pack but has NOT been run inside a
// Unity editor by us (we build and test in Godot). It uses only stable editor
// APIs (TextureImporter, SpriteMetaData, AnimationClip). If anything fails on
// your Unity version, the singles/ folder in the zip holds every frame as its
// own PNG — drag those in and set Filter Mode to Point yourself.
#if UNITY_EDITOR
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEngine;

public static class MossboundImporter
{
    const string PackDir = "Assets/MossboundRuins";
    const string ClipDir = "Assets/MossboundRuins/Clips";

    [MenuItem("Tools/Mossbound Ruins/Import pack")]
    public static void Import()
    {
        string atlasPng = Path.Combine(PackDir, "atlas.png");
        string atlasJson = Path.Combine(PackDir, "atlas.json");
        string animJson = Path.Combine(PackDir, "animations.json");
        if (!File.Exists(atlasPng) || !File.Exists(atlasJson) || !File.Exists(animJson))
        {
            EditorUtility.DisplayDialog("Mossbound Ruins",
                "Put atlas.png, atlas.json and animations.json into " + PackDir + " first.", "OK");
            return;
        }

        // 1. Point filtering, no mipmaps, no compression: pixels stay sharp.
        var importer = (TextureImporter)AssetImporter.GetAtPath(atlasPng);
        importer.textureType = TextureImporterType.Sprite;
        importer.spriteImportMode = SpriteImportMode.Multiple;
        importer.filterMode = FilterMode.Point;
        importer.mipmapEnabled = false;
        importer.textureCompression = TextureImporterCompression.Uncompressed;
        importer.alphaIsTransparency = true;

        // 2. One SpriteMetaData per atlas frame. Unity rects count from the
        //    bottom-left; atlas.json counts from the top-left, so flip Y.
        //    JsonUtility cannot read JSON dictionaries, so both files are
        //    parsed with the small splitter at the bottom of this script.
        string atlasText = File.ReadAllText(atlasJson);
        string metaObj = InnerObject(atlasText, "\"meta\"");
        string sizeObj = InnerObject(metaObj, "\"size\"");
        int atlasH = ReadInt(sizeObj, "\"h\"");
        var metas = new List<SpriteMetaData>();
        foreach (var entry in SplitTopLevel(InnerObject(atlasText, "\"frames\"")))
        {
            string rectObj = InnerObject(entry.Value, "\"frame\"");
            int fx = ReadInt(rectObj, "\"x\"");
            int fy = ReadInt(rectObj, "\"y\"");
            int fw = ReadInt(rectObj, "\"w\"");
            int fh = ReadInt(rectObj, "\"h\"");
            var m = new SpriteMetaData
            {
                name = entry.Key,
                rect = new Rect(fx, atlasH - fy - fh, fw, fh),
                // Bottom-centre pivot: platformer sprites stand on the ground,
                // so the origin sits at the feet, not the middle of the frame.
                alignment = (int)SpriteAlignment.BottomCenter,
                pivot = new Vector2(0.5f, 0f),
            };
            metas.Add(m);
        }
        importer.spritesheet = metas.ToArray();
        EditorUtility.SetDirty(importer);
        importer.SaveAndReimport();

        // 3. Look up every sliced sprite by name.
        var sprites = new Dictionary<string, Sprite>();
        foreach (Object o in AssetDatabase.LoadAllAssetsAtPath(atlasPng))
        {
            var sp = o as Sprite;
            if (sp != null) sprites[sp.name] = sp;
        }

        // 4. One AnimationClip per animation, at the pack's own fps.
        if (!AssetDatabase.IsValidFolder(ClipDir))
            AssetDatabase.CreateFolder(PackDir, "Clips");
        var anims = ReadAnimations(File.ReadAllText(animJson));
        int made = 0;
        foreach (var kv in anims)
        {
            var clip = new AnimationClip { frameRate = kv.Value.fps };
            var settings = AnimationUtility.GetAnimationClipSettings(clip);
            settings.loopTime = kv.Value.loop;
            AnimationUtility.SetAnimationClipSettings(clip, settings);
            var binding = EditorCurveBinding.PPtrCurve("", typeof(SpriteRenderer), "m_Sprite");
            var keys = new ObjectReferenceKeyframe[kv.Value.frames.Count];
            for (int i = 0; i < keys.Length; i++)
            {
                string frameName = kv.Value.frames[i];
                if (!sprites.ContainsKey(frameName))
                {
                    Debug.LogWarning("Mossbound: frame missing from atlas: " + frameName);
                    continue;
                }
                keys[i] = new ObjectReferenceKeyframe
                {
                    time = i / (float)kv.Value.fps,
                    value = sprites[frameName],
                };
            }
            AnimationUtility.SetObjectReferenceCurve(clip, binding, keys);
            AssetDatabase.CreateAsset(clip, ClipDir + "/" + kv.Key + ".anim");
            made++;
        }
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();
        Debug.Log("Mossbound Ruins: " + metas.Count + " sprites sliced, " + made + " clips built.");
        EditorUtility.DisplayDialog("Mossbound Ruins",
            metas.Count + " sprites sliced, " + made + " animation clips built in " + ClipDir + ".", "OK");
    }

    // --- minimal JSON reading (JsonUtility cannot read dictionaries, so the
    //     two files are parsed with a tiny splitter local to this script) ---
    class Anim { public int fps; public bool loop; public List<string> frames = new List<string>(); }

    // The { ... } object that follows "key": in json, or "" if absent.
    static string InnerObject(string json, string key)
    {
        int i = json.IndexOf(key);
        if (i < 0) return "";
        int open = json.IndexOf('{', i + key.Length);
        if (open < 0) return "";
        int depth = 1, j = open + 1;
        while (j < json.Length && depth > 0)
        {
            if (json[j] == '{') depth++;
            else if (json[j] == '}') depth--;
            j++;
        }
        return json.Substring(open, j - open);
    }

    static Dictionary<string, Anim> ReadAnimations(string json)
    {
        var result = new Dictionary<string, Anim>();
        foreach (var entry in SplitTopLevel(json))
        {
            var a = new Anim();
            a.fps = ReadInt(entry.Value, "\"fps\"");
            a.loop = entry.Value.Contains("\"loop\": true");
            int fi = entry.Value.IndexOf("\"frames\"");
            if (fi >= 0)
            {
                int open = entry.Value.IndexOf('[', fi);
                int close = entry.Value.IndexOf(']', open);
                foreach (var piece in entry.Value.Substring(open + 1, close - open - 1).Split(','))
                {
                    string s = piece.Trim().Trim('"');
                    if (s.Length > 0) a.frames.Add(s);
                }
            }
            result[entry.Key] = a;
        }
        return result;
    }

    static int ReadInt(string json, string key)
    {
        int i = json.IndexOf(key);
        if (i < 0) return 8;
        int colon = json.IndexOf(':', i);
        int end = colon + 1;
        while (end < json.Length && (char.IsDigit(json[end]) || json[end] == ' ')) end++;
        int v;
        return int.TryParse(json.Substring(colon + 1, end - colon - 1).Trim(), out v) ? v : 8;
    }

    // Split a flat { "name": { ... }, ... } object into name -> inner json.
    static Dictionary<string, string> SplitTopLevel(string json)
    {
        var result = new Dictionary<string, string>();
        int i = json.IndexOf('{');
        if (i < 0) return result;
        i++;
        while (i < json.Length)
        {
            int q1 = json.IndexOf('"', i);
            if (q1 < 0) break;
            int q2 = json.IndexOf('"', q1 + 1);
            string key = json.Substring(q1 + 1, q2 - q1 - 1);
            int open = json.IndexOf('{', q2);
            if (open < 0) break;
            int depth = 1, j = open + 1;
            while (j < json.Length && depth > 0)
            {
                if (json[j] == '{') depth++;
                else if (json[j] == '}') depth--;
                j++;
            }
            result[key] = json.Substring(open, j - open);
            i = j;
        }
        return result;
    }
}
#endif
