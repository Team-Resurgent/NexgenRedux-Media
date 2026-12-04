// Breaking things: #include "engine:fracture.as"
//
// shatter() breaks a box (a crate, a wall, a pane of glass) into pieces, each a body of its own that falls, tumbles and
// stacks: where the box was, as it was turned and moving, and thrown out from where it was hit. The pieces are the box
// cut up around points scattered in it, more of them near the hit, so it breaks small there and large further away
// (Voronoi cells: each piece is all that is nearer its point than any other). Their outsides are the box's colour and
// the new faces, where it broke, another.
//
//     array<Entity@>@ bits = shatter(crate, 12, hitPlace, 4, Color(0.7f, 0.5f, 0.3f), Color(0.9f, 0.8f, 0.6f));
//     ...                                   // each is an Entity: give it a lifetime, a sound when it lands, and so on
//
// The box is the entity's size (or the size given), as SolidBox and cube(Vec3(1, 1, 1)) make it. The original goes.
// The pieces' mass shares out the original's (by how big each is), or 1 a piece if it had none.

class FracturePiece
{
    array<array<Vec3>> faces;   // convex polygons, counter-clockwise seen from outside
    array<bool> broken;         // which are new faces, where it broke
}

// Cuts away what is beyond a plane (where normal . p > distance), and closes the cut with a face.
FracturePiece@ fractureCut(FracturePiece@ piece, const Vec3 &in normal, float distance)
{
    FracturePiece@ result = FracturePiece();
    array<Vec3> cap;
    for (uint f = 0; f < piece.faces.length(); f++)
    {
        const array<Vec3>@ poly = piece.faces[f];
        array<Vec3> kept;
        uint count = poly.length();
        for (uint i = 0; i < count; i++)
        {
            Vec3 a = poly[i], b = poly[(i + 1) % count];
            float da = normal.dot(a) - distance, db = normal.dot(b) - distance;
            if (da <= 0)
                kept.insertLast(a);
            if ((da <= 0) != (db <= 0))
            {
                Vec3 at = a + (b - a) * (da / (da - db));
                kept.insertLast(at);
                cap.insertLast(at);
            }
        }
        if (kept.length() >= 3)
        {
            result.faces.insertLast(kept);
            result.broken.insertLast(piece.broken[f]);
        }
    }
    // The cut's corners, once each, in order round their middle, facing out along the normal.
    array<Vec3> corners;
    for (uint i = 0; i < cap.length(); i++)
    {
        bool known = false;
        for (uint k = 0; k < corners.length() && !known; k++)
            known = (corners[k] - cap[i]).lengthSquared() < 1e-8f;
        if (!known)
            corners.insertLast(cap[i]);
    }
    if (corners.length() >= 3)
    {
        Vec3 middle;
        for (uint i = 0; i < corners.length(); i++)
            middle += corners[i];
        middle = middle / float(corners.length());
        Vec3 u = (corners[0] - middle).normalized();
        Vec3 v = normal.cross(u);
        array<float> angles;
        for (uint i = 0; i < corners.length(); i++)
        {
            Vec3 d = corners[i] - middle;
            angles.insertLast(atan2(d.dot(v), d.dot(u)));
        }
        // Few corners: sorted by hand.
        for (uint i = 1; i < corners.length(); i++)
            for (uint k = i; k > 0 && angles[k] < angles[k - 1]; k--)
            {
                float t = angles[k]; angles[k] = angles[k - 1]; angles[k - 1] = t;
                Vec3 p = corners[k]; corners[k] = corners[k - 1]; corners[k - 1] = p;
            }
        result.faces.insertLast(corners);
        result.broken.insertLast(true);
    }
    return result;
}

array<Vec3> fractureQuad(const Vec3 &in a, const Vec3 &in b, const Vec3 &in c, const Vec3 &in d)
{
    array<Vec3> result = { a, b, c, d };
    return result;
}

array<Entity@>@ shatter(Entity@ thing, uint pieces = 8, Vec3 hit = Vec3(), float push = 3, const Color &in outside = White, const Color &in inside = Color(0.85f, 0.82f, 0.75f), Vec3 size = Vec3())
{
    array<Entity@> made;
    if (thing is null)
        return made;
    pieces = pieces < 2 ? 2 : pieces > 40 ? 40 : pieces;
    if (size.lengthSquared() == 0)
        size = thing.size;
    Vec3 half = size * 0.5f;
    Quat turn = thing.orientation;
    Vec3 middle = thing.place;
    if (hit.lengthSquared() == 0)
        hit = middle;
    Vec3 hitHere = turn.inverse() * (hit - middle);
    hitHere = Vec3(clamp(hitHere.x, -half.x, half.x), clamp(hitHere.y, -half.y, half.y), clamp(hitHere.z, -half.z, half.z));

    // Points to break around: anywhere in it, drawn toward the hit.
    array<Vec3> seeds;
    for (uint i = 0; i < pieces; i++)
    {
        Vec3 p(random(-half.x, half.x), random(-half.y, half.y), random(-half.z, half.z));
        seeds.insertLast(p + (hitHere - p) * (random(0, 1) * random(0, 1) * 1.4f));
    }

    // The box, as six faces.
    FracturePiece@ box = FracturePiece();
    Vec3 h = half;
    box.faces.insertLast(fractureQuad(Vec3(h.x, -h.y, -h.z), Vec3(h.x, h.y, -h.z), Vec3(h.x, h.y, h.z), Vec3(h.x, -h.y, h.z)));
    box.faces.insertLast(fractureQuad(Vec3(-h.x, -h.y, -h.z), Vec3(-h.x, -h.y, h.z), Vec3(-h.x, h.y, h.z), Vec3(-h.x, h.y, -h.z)));
    box.faces.insertLast(fractureQuad(Vec3(-h.x, h.y, -h.z), Vec3(-h.x, h.y, h.z), Vec3(h.x, h.y, h.z), Vec3(h.x, h.y, -h.z)));
    box.faces.insertLast(fractureQuad(Vec3(-h.x, -h.y, -h.z), Vec3(h.x, -h.y, -h.z), Vec3(h.x, -h.y, h.z), Vec3(-h.x, -h.y, h.z)));
    box.faces.insertLast(fractureQuad(Vec3(-h.x, -h.y, h.z), Vec3(h.x, -h.y, h.z), Vec3(h.x, h.y, h.z), Vec3(-h.x, h.y, h.z)));
    box.faces.insertLast(fractureQuad(Vec3(-h.x, -h.y, -h.z), Vec3(-h.x, h.y, -h.z), Vec3(h.x, h.y, -h.z), Vec3(h.x, -h.y, -h.z)));
    for (uint i = 0; i < 6; i++)
        box.broken.insertLast(false);

    float whole = size.x * size.y * size.z;
    float density = (thing.mass > 0 ? thing.mass : float(pieces)) / max(whole, 1e-6f);
    Vec3 moving = thing.motion;
    for (uint i = 0; i < pieces; i++)
    {
        FracturePiece@ piece = box;
        for (uint k = 0; k < pieces && piece.faces.length() >= 4; k++)
        {
            Vec3 d = seeds[k] - seeds[i];
            if (k == i || d.lengthSquared() < 1e-8f)
                continue;
            Vec3 n = d.normalized();
            @piece = fractureCut(piece, n, n.dot((seeds[i] + seeds[k]) * 0.5f));
        }
        if (piece.faces.length() < 4)
            continue;
        // Its middle, and how big it is: a cone from the middle to each face.
        Vec3 centre;
        uint corners = 0;
        for (uint f = 0; f < piece.faces.length(); f++)
            for (uint c = 0; c < piece.faces[f].length(); c++)
            {
                centre += piece.faces[f][c];
                corners++;
            }
        centre = centre / float(corners);
        float volume = 0;
        Mesh@ mesh = Mesh();
        for (uint f = 0; f < piece.faces.length(); f++)
        {
            const array<Vec3>@ poly = piece.faces[f];
            Vec3 normal = (poly[1] - poly[0]).cross(poly[2] - poly[0]);
            for (uint c = 3; normal.lengthSquared() < 1e-12f && c < poly.length(); c++)
                normal = (poly[1] - poly[0]).cross(poly[c] - poly[0]);
            normal = normal.normalized();
            Color color = piece.broken[f] ? inside : outside;
            uint first = mesh.vertices;
            // A little smaller than it was, so that the pieces don't begin pressed together and fly apart.
            for (uint c = 0; c < poly.length(); c++)
            {
                Vec3 d = poly[c] - centre;
                float length = d.length();
                mesh.vertex(d * (length > 0 ? 1 - min(0.012f, length * 0.15f) / length : 1), normal, color);
            }
            for (uint c = 1; c + 1 < poly.length(); c++)
            {
                mesh.triangle(first, first + c, first + c + 1);
                volume += abs((poly[0] - centre).dot((poly[c] - centre).cross(poly[c + 1] - centre))) / 6;
            }
        }
        // Slivers are dust: they go. None is so light that what hits it sends it flying.
        float share = whole / float(pieces);
        if (volume < share * 0.03f)
            continue;
        Entity@ e = Space::spawn(middle + turn * centre);
        e.orientation = turn;
        e.mesh(mesh);
        e.convex(16);
        e.mass = max(volume, share * 0.25f) * density;
        e.gravity = 1;
        e.friction = 0.7f;
        e.bounce = 0.1f;
        Vec3 away = e.place - hit;
        away = away.lengthSquared() > 1e-6f ? away.normalized() : Vec3(0, 1, 0);
        // Those nearest the hit go fastest.
        float near = 1 / (1 + (e.place - hit).length() * 2);
        e.motion = moving + away * (push * (0.4f + near) * random(0.7f, 1.2f));
        e.turning = Vec3(random(-1, 1), random(-1, 1), random(-1, 1)) * (push * 60 * near);
        made.insertLast(e);
    }
    thing.destroy();
    return made;
}
