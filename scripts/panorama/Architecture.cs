using static System.MathF;
using V = System.Numerics.Vector3;
partial class Facility
{
    static V origin, ex = V.UnitX, ey = V.UnitY;
    static readonly V ez = V.UnitZ;
    static V P(float x, float y, float z) => origin + x * ex + y * ey + ez * z;
    static void Set(float x = 0, float y = 0, float z = 0, float yaw = 0)
    {
        origin = new(x, y, z); ex = new(Cos(yaw), Sin(yaw), 0); ey = new(-Sin(yaw), Cos(yaw), 0);
    }
    static void Box(float x, float y, float z, float w, float d, float h, V c, int m = 0)
    {
        var a = P(x, y, z); var i = ex * w; var j = ey * d; var k = ez * h;
        Quad(a + j, a + i + j, a + i + j + k, a + j + k, c, m); Quad(a, a + k, a + i + k, a + i, c, m);
        Quad(a, a + j, a + j + k, a + k, c, m); Quad(a + i, a + i + k, a + i + j + k, a + i + j, c, m);
        Quad(a + k, a + i + k, a + i + j + k, a + j + k, c, m);
    }
    static void Rod(V a, V b, float r, V c, int sides = 9, float end = 0, int mat = Steel)
    {
        if (end == 0) end = r;
        var n = V.Normalize(b - a);
        var u = V.Normalize(V.Cross(n, Abs(n.Z) > .96f ? ex : ez)); var v = V.Cross(n, u); var t = u;
        for (int j = 1; j <= sides; j++)
        {
            float phi = 2 * PI * j / sides; var s = u * Cos(phi) + v * Sin(phi);
            Quad(a + t * r, b + t * end, b + s * end, a + s * r, c, mat); Face(b, b + t * end, b + s * end, c); t = s;
        }
    }

    const int Cement = 1, Panel = 2, Steel = 3, Glass = 4;
    static readonly V white = C(0xEBEFF0), zinc = C(0xADBCC5), chrome = C(0xD8DFE3), navy = C(0x1C4364),
        enamel = C(0x336F9C), yellow = C(0xF4BD25), dark = C(0x283844), grey = C(0x9EAAAF), red = C(0xAD4836);

    static void Rail(float x, float y, float z, float w, float h = 56)
    {
        int n = (int)Ceiling(w / 75);
        for (int j = 0; j <= n; j++)
        {
            float u = x + w * j / n;
            Rod(P(u, y, z), P(u, y, z + h), 2.8f, yellow);
            Box(u - 5, y - 3, z - 3, 10, 6, 8, dark);
        }
        foreach (float t in new[] { .47f, 1f }) Rod(P(x, y, z + h * t), P(x + w, y, z + h * t), 2.7f, yellow);
        Box(x, y - 2, z, w, 4, 7, yellow);
    }
    static void Ladder(float x, float y, float z, float h)
    {
        for (int j = 0; j < 2; j++)
        {
            float u = x + j * 34;
            Rod(P(u, y, z), P(u, y, z + h), 2.7f, chrome);
            for (float t = z + 18; t < z + h; t += 126) Rod(P(u, y - 22, t), P(u, y, t), 2.5f, dark);
        }
        for (float t = z + 5; t < z + h; t += 15) Rod(P(x, y, t), P(x + 34, y, t), 1.65f, zinc);
    }
    static void Beam(V a, V b, float width, V color)
    {
        var side = V.Normalize(V.Cross(b - a, ey)) * width / 2;
        var top = ey * (width * .51f);
        Quad(a - side, b - side, b + side, a + side, color * .74f);
        foreach (int sign in new[] { -1, 1 })
        {
            V v = sign * side;
            Quad(a + v - top, b + v - top, b + v + top, a + v + top, color);
            Quad(a + v + top, b + v + top, b + .78f * v + top, a + .78f * v + top, color);
        }
    }
    // A route of straight pipe runs with rounded elbows and collars at the joints.
    static void Pipe(float r, V col, params V[] p)
    {
        var a = p[0];
        for (int i = 1; i < p.Length; i++)
        {
            var b = p[i]; var axis = V.Normalize(b - a);
            float bend = i + 1 == p.Length ? 0 : Min(2 * r, Min((p[i + 1] - b).Length(), (b - a).Length()) * .39f);
            V c = b - axis * bend;
            Rod(a, c, r, col, 28);
            if ((c - a).Length() > r * 3)
            {
                V joint = V.Lerp(a, c, .33f);
                Rod(joint - axis * 3, joint + axis * 3, r + 3, dark, 24);
                Rod(joint - axis * 2, joint + axis * 2, r + 3.7f, zinc, 24);
            }
            if (bend > 0)
            {
                var next = V.Normalize(p[i + 1] - b);
                var center = c + next * bend;
                for (int j = 1; j <= 12; j++)
                {
                    float t = PI * j / 24;
                    V e = center + bend * (Sin(t) * axis - Cos(t) * next);
                    Rod(c - V.Normalize(e - c) * r * .09f, e, r, col, 24);
                    c = e;
                }
            }
            a = c;
        }
    }
    static void Vent(float x, float y, float z, float w, float h)
    {
        Box(x - 4, y - 5, z - 4, w + 8, 10, h + 8, zinc, Steel);
        Box(x, y + 4, z, w, 2, h, dark);
        for (float t = 5; t < h; t += 7) Box(x, y + 6, z + t, w, 6, 2.7f, grey, Steel);
        for (float t = 72; t < w; t += 72) Box(x + t, y + 6, z, 3, 7, h, zinc);
    }
    static void Windows(float x, float z, float w, float h, int count)
    {
        float step = w / count;
        Box(x - 5, 2, z - 6, w + 10, 13, h + 11, dark);
        for (int i = 0; i < count; i++)
        {
            float u = x + i * step;
            V baseCol = Pick(0x40637A, 0x2B4C65, 0x4B6375, 0x456276);
            Box(u, 12, z, step - 4, 4, h, baseCol, Glass);
            Box(u - .5f, 15, z, 3, 4, h, zinc);
            Box(u + 3, 16, z + h * .64f, step - 7, 3, 2.7f, grey);
            if (i % 3 == 0) Box(u + 4, 16, z + h * .56f, step * .42f, 1, 3, chrome);
        }
        Box(x - 8, 3, z - 9, w + 16, 25, 4, chrome);
        Box(x - 7, 3, z + h + 4, w + 14, 21, 5, white);
    }
    // Stencilled two-digit loading-bay numbers.
    static void Sign(int number, float x, float y, float z, float h)
    {
        int[] mask = { 63, 6, 91, 79, 102, 109, 125, 7, 127, 111 };
        float d = h * .095f, w = h * .53f;
        Box(x - h * .19f, y - 1, z - h * .15f, h * 1.52f, 7, h * 1.3f, navy);
        Box(x - h * .19f, y + 6, z - h * .15f, h * .065f, 1, h * 1.3f, yellow);
        for (int i = 0; i < 2; i++)
        {
            int m = mask[i == 0 ? number / 10 : number % 10]; float u = x + i * .65f * h;
            for (int j = 0; j < 7; j++)
            {
                if ((m & (1 << j)) == 0) continue;
                if (j == 0 || j == 3 || j == 6) Box(u + d / 2, y + 6, z + (j == 0 ? h - d : j == 3 ? 0 : (h - d) / 2), w - d, 1, d, white);
                else Box(u + (j < 3 ? w - d : 0), y + 6, z + (j == 1 || j == 5 ? h / 2 : d / 2), d, 1, h / 2 - d / 2, white);
            }
        }
    }
    static void Bumper(float x, float y, float z, float width)
    {
        Box(x, y - 3, z, width, 8, 22, yellow);
        for (float t = 4; t < width - 20; t += 27) Quad(P(x + t, y + 6, z), P(x + t + 12, y + 6, z), P(x + t + 23, y + 6, z + 22), P(x + t + 11, y + 6, z + 22), dark);
    }
    static void Dock(float x, float w, float h, bool open = false)
    {
        Box(x - 13, 2, 0, w + 26, 18, h + 13, navy);
        Box(x, 20, 0, w, 6, h, dark);
        for (float k = open ? h * .43f : 4; k < h; k += 12)
        {
            Box(x + 7, 25, k, w - 14, 4, 11, enamel * .9f, Panel);
            Box(x + 7, 29, k + 10, w - 14, 2, 1.4f, enamel * 1.24f);
        }
        foreach (float t in new[] { x - 4, x + w + 4 })
        {
            Box(t - 5, 18, 0, 10, 22, h, chrome, Steel);
            Rod(P(t, 62, 0), P(t, 62, 84), 7, yellow);
            Rod(P(t, 62, 52), P(t, 62, 65), 7.5f, dark);
        }
        if (open)
        {
            for (int j = 0; j < 4; j++) Box(x + 16 + j * w / 4, 30, h * .34f, w * .13f, 3, 3, white);
            Bumper(x, 28, h * .43f, w);
        }
        Box(x - 32, 0, h + 24, w + 64, 89, 10, zinc, Steel);
        Box(x - 33, 86, h + 23, w + 66, 6, 14, navy);
        Box(x + w * .32f, 69, h + 18, w * .36f, 11, 5, white);
        Box(x - 35, 8, 45, 17, 9, 28, red);
    }
}
