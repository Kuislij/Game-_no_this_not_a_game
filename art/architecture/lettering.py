"""Resolve overlapping Cyrillic strokes using fonttools and skia-pathops."""
from pathlib import Path
import json
from fontTools.ttLib import TTFont
from fontTools.ttLib.removeOverlaps import removeOverlaps
from fontTools.pens.basePen import BasePen
from fontTools.varLib.instancer import instantiateVariableFont

class Contour(BasePen):
    def __init__(self,glyphs):
        super().__init__(glyphs)
        self.rings=[]
        self.x=0

    def _moveTo(self,p):
        self.rings.append([])
        self._lineTo(p)

    def _lineTo(self,p):
        v=[round(self.x+p[0],2),round(p[1],2)]
        if not self.rings[-1] or self.rings[-1][-1]!=v:
            self.rings[-1].append(v)

    def _qCurveToOne(self,control,end):
        start=self._getCurrentPoint()
        error=max(abs(start[i]+end[i]-2*control[i]) for i in (0,1))
        n=min(9,max(2,int((error/3.)**.5)))
        for j in range(1,n+1):
            t=j/n
            self._lineTo([(1-t)**2*start[i]+2*(1-t)*t*control[i]+t*t*end[i] for i in (0,1)])

    def _closePath(self):
        ring=self.rings[-1]
        if ring[-1]==ring[0]:
            ring.pop()

root=Path(__file__).resolve().parents[2]
font=TTFont(root/'memory/fonts/CormorantGaramond.ttf')
instantiateVariableFont(font,{'wght':625},inplace=True)
sign='ДОНБАСС   ОПЕРА'
removeOverlaps(font,{font.getBestCmap()[ord(c)] for c in sign})
glyphs=font.getGlyphSet()
outlines=Contour(glyphs)
for c in sign:
    glyph=glyphs[font.getBestCmap()[ord(c)]]
    glyph.draw(outlines)
    outlines.x+=glyph.width+font['head'].unitsPerEm*.083
out=root/'build/architecture'
out.mkdir(parents=True,exist_ok=True)
(out/'lettering.json').write_text(json.dumps(outlines.rings))
