// Art.metal, run as C++: his net has to land where the engine says his joints are.
#include "art.h"
#include <cstdio>
#include <cstdlib>
#include <vector>
int main(int argc, char **argv) {
    static_assert(sizeof(NetPoint) == 48 && sizeof(NetBone) == 32 && sizeof(Bit) == 32 && sizeof(Page) == 48, "Art.metal and JoshView.swift are laid out differently");
    FILE *f = fopen(argv[1], "rb"); uint head[2]; if (!f || fread(head, 4, 2, f) != 2) return 1;
    std::vector<NetPoint> net(head[0]); if (fread(net.data(), 48, head[0], f) != head[0]) return 1;
    std::vector<NetBone> bones; float v[8]; FILE *b = fopen(argv[2], "r"); while (b && fscanf(b, "%f%f%f%f%f%f%f%f", v, v+1, v+2, v+3, v+4, v+5, v+6, v+7) == 8) bones.push_back({float4(v[0], v[1], v[2], v[3]), float4(v[4], v[5], v[6], v[7])});
    if (bones.size() != 18) { puts("no bones"); return 1; }
    Page page{float2(0, 0), float2(393, 852), float2(1045, 1690), 1, 30, 3, 2.6f, 1, 0};
    int bad = 0; float worst = 0;
    for (uint i = 0; i < head[0]; i++) {
        Speck s = netVertex(i, net.data(), bones.data(), page);
        if (!(fabsf(s.page.x) < 2000 && fabsf(s.page.y) < 2000) || s.position.w != 1) bad++;
        // Drawn as he was, every point's where it was drawn.
        float far = length(s.page - float2(net[i].rest)); if (far > worst) worst = far;
        artFragment(s, texture2d<float>(), page);
    }
    Bit bit{float4(200, 300, 0, 0), float4(60, 40, 0, 0)}; Speck corner = bitVertex(3, bit, page);
    if (fabsf(corner.page.x - 230) > .01f || fabsf(corner.page.y - 320) > .01f) { puts("a thing's corner is in the wrong place"); return 1; }
    printf("shader ok: %u points, %d wild, the furthest from where it was drawn %.3f\n", head[0], bad, worst);
    return bad || worst > 0.01f;
}
