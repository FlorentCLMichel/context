return {
    [[
        <svg>
            <rect x="0" y="0" width="010" height="010" fill="blue" />
            <rect x="0" y="0" width="200" height="200" fill="none" stroke="red" />
            <text x="000" y="100"
                ><tspan x="000" y="20">[00,20]</tspan
                ><tspan x="010" y="10">[10,10]</tspan
            ></text>
            <text x="060" y="080" font-size="10px"
                ><tspan x="060" y="40" font-size="20px">(60,40)</tspan
                ><tspan x="070" y="70" font-size="15px">(70,70)</tspan
            ></text>
            <text x="100" y="100"><tspan x="080" y="80">/80,80/</tspan
                ><tspan x="090" y="90">/90,90/</tspan
            ></text>
        </svg>
    ]],
    [[
        <svg>
            <rect x="0" y="0" width="200" height="200" fill="none" stroke="red" />
            <text x="000" y="100">label:1</text>
            <text x="060" y="080">label:2</text>
            <text x="100" y="120">label:3</text>
        </svg>
    ]],
    [[
        <svg>
            <circle
                cx="50" cy="50" r="40"
                stroke="green" stroke-width="10" stroke-opacity="0.3"
                fill="red" fill-opacity="0.3"
            />
            <circle
                cx="150" cy="50" r="40"
                stroke="green" stroke-width="10"
                fill="red"
                opacity="0.3"
            />
        </svg>
    ]],
    [[
        <svg>
            <text x="0" y="0"  dx="10,20,50,60,-20" dy="10,20,30,40,40,60">text is a bit of a mess</text>
            <text x="0" y="60" dx="10,20,50,60,-20" dy="10,20,30,40,40,60">text is a bit of a mess</text>
        </svg>
    ]],
    [[
        <svg>
          <g>
            <rect x="0"   y="0" width="50" height="50" fill-opacity="0.5" fill="#770000"/>
            <rect x="25"  y="0" width="50" height="50" fill-opacity="0.5" fill="#000077"/>
          </g>
          <g>
            <rect x="100" y="0" width="50" height="50" opacity="0.5" fill="#770000"/>
            <rect x="125" y="0" width="50" height="50" opacity="0.5" fill="#000077"/>
          </g>
          <g fill-opacity="0.5">
            <rect x="200" y="0" width="50" height="50" fill="#770000"/>
            <rect x="225" y="0" width="50" height="50" fill="#000077"/>
          </g>
          <g opacity="0.5">
            <rect x="300" y="0" width="50" height="50" fill="#770000"/>
            <rect x="325" y="0" width="50" height="50" fill="#000077"/>
          </g>
        </svg>
    ]],

-- Snippets for "Our own snippets" in svg-lmtx.tex, made while improving gradients, opacity and
-- colors in mlib-svg.lmt (2026). They go after the snippets that are already there, so the
-- \dorecurse in svg-lmtx.tex grows by the number of entries here. Each one says in a comment
-- what one should see, which is what a web browser shows.

    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="300" height="100">
          <!-- Without x1, y1, x2 and y2 a linear gradient runs from left to right. -->
          <defs>
            <linearGradient id="g">
              <stop offset="0" stop-color="red"/>
              <stop offset="1" stop-color="blue"/>
            </linearGradient>
          </defs>
          <rect width="300" height="100" fill="url(#g)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="420" height="100">
          <!-- The same corners in the units of the box (left) and in user units (right). In the box
               the gradient is laid out in a unit square and then stretched, so the top right and
               bottom left corners get the same purple; in user units the lines of equal color are
               perpendicular to the line from corner to corner. -->
          <defs>
            <linearGradient id="box" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stop-color="red"/>
              <stop offset="1" stop-color="blue"/>
            </linearGradient>
            <linearGradient id="user" gradientUnits="userSpaceOnUse" x1="220" y1="0" x2="420" y2="100">
              <stop offset="0" stop-color="red"/>
              <stop offset="1" stop-color="blue"/>
            </linearGradient>
          </defs>
          <rect x="0"   width="200" height="100" fill="url(#box)"/>
          <rect x="220" width="200" height="100" fill="url(#user)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="320" height="100">
          <!-- A radial gradient has its end circle at half the box (left: red where it touches the
               sides), r makes it larger (middle: red only in the corners), and fx and fy move the
               focal point (right: the light comes from the top left). -->
          <defs>
            <radialGradient id="default">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="red"/>
            </radialGradient>
            <radialGradient id="large" r="0.7">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="red"/>
            </radialGradient>
            <radialGradient id="focal" fx="0.25" fy="0.25">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="darkred"/>
            </radialGradient>
          </defs>
          <rect x="0"   width="100" height="100" fill="url(#default)"/>
          <rect x="110" width="100" height="100" fill="url(#large)"/>
          <circle cx="270" cy="50" r="50" fill="url(#focal)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="220" height="100">
          <!-- The same radial gradient in the units of the box (left) and in user units (right). -->
          <defs>
            <radialGradient id="box" cx="0.5" cy="0.5" r="0.4" fx="0.3" fy="0.3">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="#008000"/>
            </radialGradient>
            <radialGradient id="user" gradientUnits="userSpaceOnUse" cx="170" cy="50" r="40" fx="150" fy="30">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="#008000"/>
            </radialGradient>
          </defs>
          <rect x="0"   width="100" height="100" fill="url(#box)"/>
          <rect x="120" width="100" height="100" fill="url(#user)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="320" height="100">
          <!-- In the units of the box a radial gradient is stretched with the box, so on a box that is
               not square it becomes an ellipse that touches the four sides. -->
          <defs>
            <radialGradient id="wide">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="blue"/>
            </radialGradient>
          </defs>
          <rect width="320" height="100" fill="url(#wide)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="210" height="100">
          <!-- A gradientTransform applies in the unit square of the box: rotate(45) turns around the top
               left corner of the box, so blue is reached at about 0.7 of the diagonal (left); a scale
               around the middle squeezes the circle into an ellipse (right). -->
          <defs>
            <linearGradient id="turned" gradientTransform="rotate(45)">
              <stop offset="0" stop-color="red"/>
              <stop offset="1" stop-color="blue"/>
            </linearGradient>
            <radialGradient id="squeezed" gradientTransform="translate(0.5,0.5) scale(1,0.5) translate(-0.5,-0.5)">
              <stop offset="0" stop-color="yellow"/>
              <stop offset="1" stop-color="blue"/>
            </radialGradient>
          </defs>
          <rect x="0"   width="100" height="100" fill="url(#turned)"/>
          <rect x="110" width="100" height="100" fill="url(#squeezed)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="210" height="100">
          <!-- SVG 2 adds fr, the radius of the focal circle: inside it the first color, then the
               gradient up to the end circle (left: fr="0.25", right: fr="0", the default). -->
          <defs>
            <radialGradient id="ring" fr="0.25">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="purple"/>
            </radialGradient>
            <radialGradient id="dot">
              <stop offset="0" stop-color="white"/>
              <stop offset="1" stop-color="purple"/>
            </radialGradient>
          </defs>
          <rect x="0"   width="100" height="100" fill="url(#ring)"/>
          <rect x="110" width="100" height="100" fill="url(#dot)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="300" height="80">
          <!-- Stops without stop-opacity are opaque: the red bar fades out to the right and the blue one
               is transparent only in the middle, so the black bars show through there. -->
          <defs>
            <linearGradient id="fade">
              <stop offset="0" stop-color="red"/>
              <stop offset="1" stop-color="red" stop-opacity="0"/>
            </linearGradient>
            <linearGradient id="dip">
              <stop offset="0" stop-color="blue"/>
              <stop offset="0.5" stop-color="blue" stop-opacity="0"/>
              <stop offset="1" stop-color="blue"/>
            </linearGradient>
          </defs>
          <rect y="15" width="300" height="10" fill="black"/>
          <rect y="55" width="300" height="10" fill="black"/>
          <rect y="0"  width="300" height="40" fill="url(#fade)"/>
          <rect y="40" width="300" height="40" fill="url(#dip)"/>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="200" height="100">
          <!-- The opacity of a group applies to the group as a whole, so where the circles overlap the
               red one doesn't shine through the blue one; the black bar does. -->
          <rect y="40" width="200" height="20" fill="black"/>
          <g opacity="0.5">
            <circle cx="70"  cy="50" r="40" fill="red"/>
            <circle cx="130" cy="50" r="40" fill="blue"/>
          </g>
        </svg>
    ]],
    [[
        <svg xmlns="http://www.w3.org/2000/svg" width="320" height="100">
          <!-- Color names: chartreuse, orchid, teal and green. Names that ConTeXt also knows, like green,
               get the ConTeXt color, so that one can integrate with overloaded colors; the directive
               metapost.svg.svgcolors gives the SVG ones (green is then darker, as in a browser). -->
          <rect x="0"   width="70" height="100" fill="chartreuse"/>
          <rect x="80"  width="70" height="100" fill="orchid"/>
          <rect x="160" width="70" height="100" fill="teal"/>
          <rect x="240" width="70" height="100" fill="green"/>
        </svg>
    ]],
}
