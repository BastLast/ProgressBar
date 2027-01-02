"""Keeps, of several screens in a row, the one where the bar of the HARDCORE mode is broken: pick.py <kept.png> <screens…>
The level is dark then, and the two halves have had the time to fall apart. Needs Pillow."""
import shutil,sys
from PIL import Image
kept,*screens=sys.argv[1:]
def number(path):
    """How bright the number of the level is."""
    i=Image.open(path).convert('L'); w,h=i.size; return i.crop((int(w*.45),int(h*.1),int(w*.55),int(h*.4))).getextrema()[1]
dark=[s for s in screens if 40<number(s)<150]
if not dark: sys.exit('no screen shows the broken bar: try again')
shutil.copy(dark[-1],kept)
