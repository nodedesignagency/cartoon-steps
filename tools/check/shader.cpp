// Art.metal, run as C++: his net has to land where the engine says his joints are.
#include "art.h"
#include <cstdio>
#include <cstdlib>
#include <vector>
int main(int argc, char **argv) {
    static_assert(sizeof(Squash) == 16 && sizeof(NetPoint) == 48 && sizeof(NetBone) == 32 && sizeof(Bit) == 32 && sizeof(Page) == 48, "Art.metal and JoshView.swift are laid out differently");
    FILE *f = fopen(argv[1], "rb"); uint head[3]; int bad = 0, nets = 0, points = 0; float worst = 0;
    Page page{float2(0, 0), float2(393, 852), float2(1045, 1690), 1, 30, 3, 2.6f, 1, 0};
    Squash none{float4(196, 757, 1, 1)}, half{float4(196, 757, 1, .5f)};
    while (f && fread(head, 4, 3, f) == 3) {
    std::vector<float4> home(head[2]); if (fread(home.data(), 16, head[2], f) != head[2]) return 1;
    std::vector<NetPoint> net(head[0]); if (fread(net.data(), 48, head[0], f) != head[0]) return 1;
    fseek(f, (head[1] * 2 + 3) / 4 * 4, SEEK_CUR); nets++; points += head[0];
    std::vector<NetBone> bones; for (float4 h : home) bones.push_back({float4(h.x, h.y, 0, 1), h});
    for (uint i = 0; i < head[0]; i++) {
        for (int k = 0; k < 4; k++) if ((&net[i].on.x)[k] < 0 || (&net[i].on.x)[k] >= head[2]) bad++;
        Speck s = netVertex(i, net.data(), bones.data(), page, none), low = netVertex(i, net.data(), bones.data(), page, half);
        if (fabsf((757 - low.page.y) * 2 - (757 - s.page.y)) > .01f) bad++;
        if (!(fabsf(s.page.x) < 2000 && fabsf(s.page.y) < 2000) || s.position.w != 1) bad++;
        // Drawn as he was, every point's where it was drawn.
        float far = length(s.page - float2(net[i].rest)); if (far > worst) worst = far;
        artFragment(s, texture2d<float>(), page);
    }
    }
    if (nets != 5) { printf("%d nets, not 5\n", nets); return 1; }
    Bit bit{float4(200, 300, 0, 0), float4(60, 40, 0, 0)}; Speck corner = bitVertex(3, bit, page);
    if (fabsf(corner.page.x - 230) > .01f || fabsf(corner.page.y - 320) > .01f) { puts("a thing's corner is in the wrong place"); return 1; }
    printf("shader ok: %d nets, %d points, %d wrong, the furthest from where it was drawn %.3f\n", nets, points, bad, worst);
    return bad || worst > 0.01f;
}
