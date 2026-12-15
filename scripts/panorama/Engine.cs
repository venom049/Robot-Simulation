using static System.MathF;
using V = System.Numerics.Vector3;
using System.IO.Compression;
using System.Buffers.Binary;
// Offline orthographic rendering. Both the depth and the shadow map wrap in X.
partial class Medina
{
    const int W = 8192, H = 1536, D = 2400;
    const float Ground = 1180;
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
        if (material == 1)
        {
            float weather = Sat((.34f - f + .104f * (1 - ao) + .04f * noise) * 45f);
            float rock = N(x, y, 16); float wear = Sat((.28f - f + .03f * noise) * 35f);
            float joint = (y + rock * 4) % 19 < 1.4f || (x + 22 * (int)(y / 19) + rock * 4) % 46 < 1.8f ? .74f : 1;
            a = V.Lerp(a, new V(181, 148, 111) * (.86f + .28f * rock), weather * .82f);
            a = V.Lerp(a, new V(159, 116, 81) * joint * (.88f + Hash((x / 42) & 127, y / 17) * .3f), wear);
            a *= .79f + f * .36f + noise * .139f + stain * .08f;
            a *= 1 - .27f * Sat(1 - z / 160) * (.7f + f);
            if (Abs(rock - .46f) < .017f && stain < .22f) a *= .72f;
        }
        else if (material == 2)
        {
            a *= .63f + .36f * N(x, y * .08f, 4) + f * .34f + .13f * noise;
            a = V.Lerp(a, C(0xCAB499), Sat((.335f - f + noise * .055f) * 18) * .67f);
        }
        else if (material == 3)
        {
            a *= .75f + .46f * f + .24f * noise;
        }
        else a *= .90f + f * .2f + .08f * noise;
        float haze = layer == 2 ? .54f : layer == 3 ? .10f : .055f;
        var rgb = a * (new V(.54f, .585f, .66f) + new V(.84f, .741f, .60f) * sunlight) * ao;
        rgb += new V(13, 13, 14) * (1 - sunlight);
        return V.Lerp(rgb, new V(240, 221, 196), haze + Sat(-d / 1450) * .48f);
    }
    static V sky(int x, int y)
    {
        float f = Sat(y / 837f);
        float cloud = N(x, y * 2, 256) * .55f + N(x, y * 3, 128) * .26f + N(x, y * 4, 64) * .13f + N(x, y * 4, 32) * .06f;
        var rgb = V.Lerp(new V(100, 159, 198), new V(251, 235, 206), Pow(f, .88f));
        return V.Lerp(rgb, new V(255, 251, 242), Sat((cloud - .55f) * 4) * .45f) + new V((Hash(x, y) - .5f) * 2);
    }
    static V Ridge(int x, int y)
    {
        float line = 415 + N(x, 1, 1024) * 220 + N(x, 100, 256) * 132 + N(x, 350, 64) * 49 + N(x, 3, 8) * 17;
        if (y < line) return V.Zero;
        var a = new V(203, 183, 160) * (1 + (N(x, y, 64) - .5f) * .17f);
        return V.Lerp(a, C(0xEAD8BC), Sat((y - line) / 190) * .77f);
    }
    static byte U(float v) => (byte)Math.Clamp((int)(v + .5f), 0, 255);
    static void Export(int layer, string name, string folder, int scale)
    {
        Console.WriteLine(name);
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
                int p = i * 4 + y + 1;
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
