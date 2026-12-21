using static System.MathF;
using V = System.Numerics.Vector3;
using System.IO.Compression;
using System.Buffers.Binary;
// Offline orthographic rendering. Both the depth and the shadow map wrap in X.
partial class Facility
{
    const int W = 8192, H = 1536, D = 2400;
    const float Ground = 1150;
    static float[] depth = new float[W * H], shadow = new float[W * D];
    static V[] albedo = new V[W * H];
    static byte[] kind = new byte[W * H];
    static float[] normals = new float[W * H];
    static Random rng = new(61384);
    static float R(float a, float b) => a + (b - a) * rng.NextSingle();
    static bool Chance(float p) => rng.NextSingle() < p;
    static V C(int hex) => new V(hex >> 16, (hex >> 8) & 255, hex & 255);
    static V Pick(params int[] hex) => C(hex[rng.Next(hex.Length)]);
    static float Sat(float a) => Math.Clamp(a, 0, 1);
    static float Hash(int x, int y) { uint u = (uint)(x * 1900859 + y * 723173); u = (u ^ (u >> 16)) * 0x7feb352du; u = (u ^ (u >> 15)) * 0x846ca68bu; return (u ^ (u >> 16)) * (1f / 4294967296f); }
    static float N(float x, float y, int period)
    {
        float u = x / period, v = y / period; int i = (int)Floor(u), j = (int)Floor(v);
        u -= i; v -= j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
        int mask = W / period - 1, a = i & mask, b = (i + 1) & mask;
        return (Hash(a, j) * (1 - u) + Hash(b, j) * u) * (1 - v) + (Hash(a, j + 1) * (1 - u) + Hash(b, j + 1) * u) * v;
    }
    static V cam(V v) => new(v.X, Ground - v.Z + v.Y * .12f, v.Y);
    static V sun(V v) => new(v.X + v.Z * .66f, v.Y - .73f * v.Z + 1730, v.Z);
    static void Face(V a, V b, V c, V color, int mat = 0)
    {
        var n = V.Normalize(V.Cross(b - a, c - a)); if (float.IsNaN(n.X)) return;
        if (n.Y + .12f * n.Z < 0) n = -n;
        float bright = Math.Max(0, V.Dot(n, new V(-.47f, .52f, .71f)));
        // The half-vector produces a narrow highlight on curved steel, broader on painted panels.
        float gloss = Math.Max(0, V.Dot(n, new V(-.263f, .851f, .454f)));
        if (mat == Steel) color = color * (.97f + .085f * n.Z) + new V(94 * Pow(gloss, 26));
        if (mat == Panel) color += new V(14 * Pow(gloss, 10));
        Raster(cam(a), cam(b), cam(c), false, bright, color, (byte)mat);
        Raster(sun(a), sun(b), sun(c), true, 0, color, 0);
    }
    static void Quad(V a, V b, V c, V d, V col, int m = 0) { Face(a, b, c, col, m); Face(a, c, d, col, m); }
    static void Raster(V a, V b, V c, bool sh, float l, V col, byte m)
    {
        var buf = sh ? shadow : depth;
        int top = Math.Max(0, (int)Floor(Min(a.Y, Min(b.Y, c.Y)))), bottom = Math.Min(sh ? D : H, (int)Ceiling(Max(a.Y, Max(b.Y, c.Y))));
        int left = (int)Floor(Min(a.X, Min(b.X, c.X))), right = (int)Ceiling(Max(a.X, Max(b.X, c.X)));
        V u = b - a, v = c - a; float den = u.X * v.Y - u.Y * v.X; if (Abs(den) < .0001f) return;
        for (int y = top; y < bottom; y++)
        {
            float dy = y + .5f - a.Y;
            for (int x = left; x < right; x++)
            {
                float dx = x + .5f - a.X, s = (dx * v.Y - dy * v.X) / den, t = (dy * u.X - dx * u.Y) / den;
                if (s < -.00001 || t < -.00001 || s + t > 1.00001) continue;
                int i = y * W + (x & (W - 1)); float z = a.Z + u.Z * s + v.Z * t;
                if (z < buf[i]) continue; buf[i] = z;
                if (!sh) { albedo[i] = col; normals[i] = l; kind[i] = m; }
            }
        }
    }
    static float AO(int x, int y, float d)
    {
        float f = 0;
        foreach (int step in new ReadOnlySpan<int>([3, 9, 26, 64]))
        {
            int off = y * W; float st = step;
            f += Sat((depth[off + ((x - step) & 8191)] - d) / st) * .026f + Sat((depth[off + ((x + step) & 8191)] - d) / st) * .026f;
            if (y >= step) f += Sat((depth[off + x - W * step] - d) / st) * .055f;
            if (y + step < H) f += Sat((depth[off + x + W * step] - d) / st) * .026f;
        }
        return 1 - f;
    }
    static V Shade(int x, int y, int layer)
    {
        int i = y * W + x; float d = depth[i], z = Ground - y + .12f * d;
        float sx = x + .66f * z, sy = d - .73f * z + 1730;
        float lit = 0;
        if (sy > 2 && sy < D - 2) for (int v = -1; v <= 1; v++) for (int u = -1; u <= 1; u++)
            if (shadow[((int)sy + v) * W + (((int)sx + u) & 8191)] < z + 3.1f) lit += 1 / 9f;
        float ao = AO(x, y, d), sunlight = lit * normals[i];
        V a = albedo[i]; float h = Hash(x, y), noise = h - .5f;
        int material = kind[i];
        float f = N(x, y, 128) * .39f + N(x, y, 32) * .22f + N(x, y, 8) * .17f + N(x, y, 4) * .11f + N(x, y, 2) * .06f + h * .05f;
        float stain = N(x, y * .22f, 16);
        // Fine material grain and downward rain tracks are periodic in world X.
        float dirt = Sat(1 - z / 120);
        switch (material)
        {
            case Cement:
                a *= .86f + f * .25f + noise * .15f - .16f * dirt + .075f * (stain - .5f);
                if ((int)z % 62 == 0) a *= .89f;
                if (stain < .32f) a *= 1 - (.32f - stain) * .6f;
                break;
            case Panel:
                a *= .947f + .1f * f + noise * .036f - .16f * dirt - .11f * Sat((.32f - stain) * 6);
                break;
            case Steel:
                a *= .945f + .10f * f + noise * .054f + (N(x, y * .1f, 4) - .5f) * .10f;
                break;
            case Glass:
                a = V.Lerp(a, C(0xB2D3EF), .52f * Sat(z / 780f) + stain * .15f);
                a *= .93f + .12f * f + .07f * noise;
                break;
            default:
                a *= .938f + .12f * f + noise * .05f;
                break;
        }
        float haze = layer == 2 ? .29f : layer == 3 ? .047f : .018f;
        var rgb = a * (new V(.51f, .585f, .67f) + new V(.88f, .79f, .68f) * sunlight) * ao;
        rgb += new V(8, 11, 15) * (1 - sunlight);
        return V.Lerp(rgb, new V(199, 220, 239), haze + Sat(-d / 1470) * .32f);
    }
    static V sky(int x, int y)
    {
        float f = Sat(y / 901f);
        float cloud = N(x, y * 2, 256) * .49f + N(x, y * 3, 128) * .28f + N(x, y * 4, 64) * .13f + N(x, y * 5, 32) * .07f + N(x, y * 5, 8) * .03f;
        var rgb = V.Lerp(C(0x72ABD7), C(0xE9F2F7), Pow(f, .85f));
        return V.Lerp(rgb, C(0xFAFCFF), Sat((cloud - .562f) * 5) * .65f) + new V((Hash(x, y) - .5f) * 1.4f);
    }
    static V Ridge(int x, int y)
    {
        float line = 743 + N(x, 1, 512) * 68 + N(x, 100, 64) * 43 + N(x, 3, 8) * 24;
        if (y < line) return V.Zero;
        return V.Lerp(C(0x93A9A7), C(0xD4E0E6), Sat((y - line) / 130) * .72f + Hash(x, y) * .20f);
    }
    static byte U(float v) => (byte)Math.Clamp((int)(v + .5f), 0, 255);
    static void Export(int layer, string name, string folder, int scale)
    {
        Console.WriteLine(name);
        // Cut the facade inside a flat panel, clear of the loading door jamb.
        int cut = layer == 3 ? 16 : 0;
        byte[] raw = new byte[H * (W * 4 + 1)];
        Parallel.For(0, H, y =>
        {
            for (int x = 0; x < W; x++)
            {
                int i = W * y + x; V c;
                if (layer == 1) c = sky(x, y);
                else if (depth[i] > -2000) c = Shade(x, y, layer);
                else if (layer == 2) c = Ridge(x, y);
                else continue;
                if (c == V.Zero) continue;
                int p = (y * W + ((x - cut) & (W - 1))) * 4 + y + 1;
                raw[p] = U(c.X); raw[p + 1] = U(c.Y); raw[p + 2] = U(c.Z); raw[p + 3] = 255;
            }
        });
        // Average only covered samples for straight-alpha PNG edges.
        int ow = W / scale, oh = H / scale;
        byte[] aa = new byte[oh * (ow * 4 + 1)];
        for (int y = 0; y < oh; y++) for (int x = 0; x < ow; x++)
        {
            int i = (y * ow + x) * 4 + y + 1, n = 0; V sum = V.Zero;
            for (int v = 0; v < scale; v++) for (int u = 0; u < scale; u++)
            {
                int j = (y * scale + v) * (W * 4 + 1) + 4 * (x * scale + u) + 1;
                if (raw[j + 3] > 0) { n++; sum += new V(raw[j], raw[j + 1], raw[j + 2]); }
            }
            if (n == 0) continue;
            sum /= n; aa[i] = U(sum.X); aa[i + 1] = U(sum.Y); aa[i + 2] = U(sum.Z); aa[i + 3] = U(255f * n / (scale * scale));
        }
        raw = aa;
        using var file = File.Create(Path.Combine(folder, name + ".png"));
        file.Write(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 });
        void Put(int n) { byte[] b = new byte[4]; BinaryPrimitives.WriteInt32BigEndian(b, n); file.Write(b); }
        void Block(string id, byte[] data)
        {
            Put(data.Length); uint crc = uint.MaxValue;
            foreach (var bytes in new[] { System.Text.Encoding.ASCII.GetBytes(id), data })
            {
                file.Write(bytes); foreach (byte b in bytes)
                {
                    crc ^= b; for (int n = 0; n < 8; n++) crc = ((crc & 1) != 0 ? 0xedb88320u : 0) ^ (crc >> 1);
                }
            }
            Put((int)~crc);
        }
        byte[] head = new byte[13]; BinaryPrimitives.WriteInt32BigEndian(head, ow); BinaryPrimitives.WriteInt32BigEndian(head.AsSpan(4), oh);
        head[8] = 8; head[9] = 6; Block("IHDR", head);
        using var zip = new MemoryStream();
        using (var zf = new ZLibStream(zip, CompressionLevel.Fastest, true)) zf.Write(raw);
        Block("IDAT", zip.ToArray()); Block("IEND", []);
    }
    static void Reset() { Array.Fill(depth, -3000); Array.Fill(shadow, -3000); }
}
