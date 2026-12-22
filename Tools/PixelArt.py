"""Draw the README illustration and the pixel artwork for SocialCard.swift."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
blue = "#204CFF"
# One character per square. The same bird appears on the preview and in the README.
pigeon = """
                       #######
                     ##.......##
                    #...........#
                   #.............#
                  #........###...#
                  #........###...#
                  #........###...####
                  #.............#....##
                  #............#######
                  #x..........x.#
                 #..x.x......x.x#
                #..x.x.x.x.x.x..#
               #..x.x.x.x.x.x.x.#
             ##....x.x.x.x.x.x...#
           ##...#######...x.x....#
         ##...##.......##.......#
       ##...##.x.x.x.x.x.#......#
      #...##..x.x.x.x.x.x.#.....#
     #..##.##..x.x.x.x.x.x#.....#
    #.##.##.##..x.x.x.x.x.#....#
   ###.##.##.##...x.x.x.x#.....#
  #..##.##.##.##........#.....#
 #.....##.##....########.....#
#.....####...###............#
########..###..##.........##
       ###       #########
                  #    #
                 #     #
               #####  #####
"""
mac = """
  ########################
 #........................#
 #.######################.#
 #.#....................#.#
 #.#..################..#.#
 #.#.##################.#.#
 #.#.##################.#.#
 #.#.#######.#####.####.#.#
 #.#.#######.#####.####.#.#
 #.#.#######.#####.####.#.#
 #.#.##########.#######.#.#
 #.#.#########..#######.#.#
 #.#.##################.#.#
 #.#.######.######.####.#.#
 #.#.#######......#####.#.#
 #.#.##################.#.#
 #.#..################..#.#
 #.#....................#.#
 #.######################.#
 #........................#
 #...b........#########...#
 #..bbb...................#
 #........................#
  ########################
   #x.x.x.x.x.x.x.x.x.x.#
   ######################
  #......................#
 #..#.#.#.#.#.#.#.#.#.#...#
#..#.#.#.##########.#.#.#..#
############################
"""
spark = ["  #", "  #", "#####", "  #", "  #"]


def sprite(rows, x, y, scale, ink, paper, shade):
    # Combine adjacent squares into horizontal runs.
    colors = {"#": ink, ".": paper, "x": shade, "b": blue}
    paths = {}
    for j, line in enumerate(rows):
        i = 0
        while i < len(line):
            ch = line[i]
            end = i + 1
            while end < len(line) and line[end] == ch:
                end += 1
            if ch in colors:
                w = (end - i) * scale
                paths.setdefault(colors[ch], []).append(
                    f"M{x+i*scale} {y+j*scale}h{w}v{scale}h-{w}z")
            i = end
    return "".join(f'<path fill="{color}" d="{"".join(parts)}"/>\n'
                   for color, parts in paths.items())


def canvas(w, h):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n'


def flight():
    s = canvas(880, 240) + """<title>A pigeon speaks to a smiling Mac</title>
<style>
@media (prefers-reduced-motion:no-preference) {
  .sound {transform-origin:center;transform-box:fill-box;animation:speak 1.4s steps(4) infinite alternate}
  @keyframes speak {0%,100% {transform:scaleY(.5)} 33% {transform:scaleY(1)} 66% {transform:scaleY(.25)}}
}
</style>
<path fill="black" stroke="white" stroke-width="2" d="M21 1H51V11H61V1H819V11H829V1H859V11H869V21H879V219H869V229H859V239H829V229H819V239H61V229H51V239H21V229H11V219H1V21H11V11H21Z"/>
"""
    s += sprite(pigeon.strip("\n").splitlines(), 75, 33, 6, "white", "black", "#aaa")
    s += sprite(mac.strip("\n").splitlines(), 610, 30, 6, "white", "black", "#aaa")
    for x, y, step in [(60, 53, 3), (117, 87, 4), (267, 181, 3), (788, 63, 3), (564, 168, 4)]:
        s += sprite(spark, x, y, step, "white", "black", "white")
    for i, size in enumerate([1,1,2,4,7,3,2,5,8,11,6,3,2,3,5,8,5,2,3,6,4,2,1,1]):
        h = size * 8
        fill = "#4876ff" if 7 <= i <= 11 else "white"
        s += (f'<rect class="sound" x="{323+i*11}" y="{110-h//2}" width="7" height="{h}" '
              f'fill="{fill}" style="animation-delay:-{i%9*.14:.2f}s"/>\n')
    return s + "</svg>\n"


def artwork():
    s = canvas(528, 448)
    s += sprite(pigeon.strip("\n").splitlines(), 0, 100, 12, "black", "white", "#555")
    s += sprite(spark, 99, 138, 10, "black", "white", "black")
    s += sprite(spark, 182, 59, 5, "black", "white", "black")
    s += sprite(spark, 448, 324, 8, "black", "white", "black")
    s += f'<path fill="{blue}" d="M384 0H504V12H516V24H528V84H516V96H468V108H456V120H444V96H384V84H372V72H360V24H372V12H384Z"/>'
    s += '<path fill="white" d="M396 36h20v20h-20zM434 36h20v20h-20zM472 36h20v20h-20z"/>'
    return s + "</svg>\n"


(root / "docs/media/flight.svg").write_text(flight())
(root / ".build").mkdir(exist_ok=True)
(root / ".build/card-art.svg").write_text(artwork())
