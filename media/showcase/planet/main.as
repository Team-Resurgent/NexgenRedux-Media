// A planet: land and sea over a ball 60 kilometres round, air and clouds about it. From orbit, turning in the sun; down
// through the clouds to a range of mountains; along over them toward the sunset, 800 metres up. Accept goes to the next.
// It is all the same land, finer where the camera is near.

class PlanetScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    float radius = 60000;
    int stage = 0;
    float t = 0, along = 0;
    Vec3 home, ahead;   // a place on land, and the way toward the sun along the ground from it

    void onEnter()
    {
        Space::sky(Color(0, 0, 0), Color(0, 0, 0));
        Space::ambient(Color(0.12f, 0.14f, 0.18f), Color(0.12f, 0.14f, 0.18f));   // the same all round: up is a different way all over a planet
        Space::planet(7, radius, 2500, 0);
        Space::planetAir(30000);
        Space::planetClouds(0.5f, 2600, 40);
        // Somewhere on land, high: of a few hundred directions, the highest.
        float best = -1e9f;
        for (int i = 0; i < 400; i++)
        {
            float a = float(i) * 2.39996f, y = 1 - (float(i) + 0.5f) / 200;
            if (abs(y) > 0.7f)
                continue;
            float r = sqrt(1 - y * y);
            Vec3 d(cos(a) * r, y, sin(a) * r);
            float h = Space::planetHeight(d);
            if (h > best)
            {
                best = h;
                home = d;
            }
        }
        Vec3 side = home.cross(Vec3(0, 1, 0)).normalized();
        ahead = side;
        // The sun low, ahead and to the right of it, so that flying on is flying into the evening.
        Space::sun((ahead * 0.6f + home.cross(ahead) * 0.8f + home * 0.16f).normalized(), Color(1.6f, 1.5f, 1.35f));
    }

    // The planet turns in orbit only: below, it keeps still under the camera.
    Vec3 onPlanet(Vec3 local)
    {
        return Space::planetTurn * local;
    }

    // A place a way round from home, toward the sun.
    Vec3 round(float metres)
    {
        float a = metres / radius;
        return (home * cos(a) + ahead * sin(a)).normalized();
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            stage = (stage + 1) % 3;
            t = 0;
            along = 0;
        }
        if (stage == 0)
        {
            // From orbit, the planet turning beneath, the edge of its air against space.
            Space::planetTurn = Quat(Vec3(0.2f, 1, 0).normalized(), t * 1.5f);
            Space::cameraUp = Vec3(0, 1, 0);
            Vec3 at = (home * 0.7f + ahead * 0.5f + Vec3(0, 0.35f, 0)).normalized() * radius * 2.8f;
            Space::camera(at, -ahead * radius * 0.25f, 50);
        }
        else if (stage == 1)
        {
            // Down through the clouds, onto the mountains.
            Space::planetTurn = Quat();
            float k = min(t / 22.0f, 1.0f);
            k = k * k * (3 - 2 * k);
            float up = lerp(radius * 1.2f, 1400, k);
            Vec3 d = round(lerp(-60000, -8000, k));
            Vec3 at = d * (radius + Space::planetHeight(d) * k + up);
            Vec3 to = round(lerp(0, 6000, k)) * (radius + 600 * k);
            Space::cameraUp = onPlanet(d);
            Space::camera(onPlanet(at), onPlanet(to), 60);
        }
        else
        {
            // Along over them, into the sunset, keeping 800 metres over whatever is under.
            Space::planetTurn = Quat();
            along += dt * 250;
            Vec3 d = round(along - 8000);
            float ground = max(Space::planetHeight(d), 0.0f);
            Vec3 at = d * (radius + ground + 800);
            Vec3 to = round(along - 5000) * (radius + ground + 500);
            Space::cameraUp = onPlanet(d);
            Space::camera(onPlanet(at), onPlanet(to), 60);
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        array<string> names = { "From orbit: the planet turning in the sun", "Down through the clouds", "Over the mountains, into the evening" };
        c.roundRect(20, 20, 780, 96, 12, Color(0, 0, 0, 0.45f));
        c.text(font, names[stage], 40, 32);
        c.text(font, "Accept: next    " + int(Space::planetPieces) + " pieces, " + int(Space::planetWaiting) + " being made", 40, 72);
    }
}
