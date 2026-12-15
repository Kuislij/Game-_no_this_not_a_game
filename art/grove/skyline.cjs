// Project the park's own winter trees to a mip-friendly optical coverage atlas.
// Run in the project root. Node >= 22.2, no dependencies.
const fs = require("node:fs");
const {crc32,deflateSync} = require("node:zlib");
const data = fs.readFileSync("memory/winter/grove/canopy.glb");
const info = JSON.parse(data.toString('utf8', 20, 20 + data.readUInt32LE(12)));
const payload = 28 + data.readUInt32LE(12);
function array(id, type, count) {
    const a=info.accessors[id], b=info.bufferViews[a.bufferView];
    return new type(data.buffer, data.byteOffset + payload + (b.byteOffset || 0) + (a.byteOffset || 0), a.count * count);
}
const size=512, superpixels=5, scale=size*superpixels;
const tile = new Uint8Array(scale*scale);
const columns=4, rows=2;
const width=size*columns, height=size*rows;
const pixels=Buffer.alloc(height * (width + 1));
function project(name, turn, x=0, s=1) {
    const primitive=info.meshes.find(m=>m.name===name).primitives[0];
    const pos=array(primitive.attributes.POSITION, Float32Array, 3);
    const idx=array(primitive.indices, Uint16Array, 1);
    const xy=[];
    for (let i=0;i<pos.length;i+=3) {
        const a = x + s*(pos[i]*Math.cos(turn) + pos[i+2]*Math.sin(turn));
        const b = s*pos[i+1];
        xy.push([(a/9.5+.5)*scale, (.973-b/9.5)*scale]);
    }
    for (let i=0;i<idx.length;i+=3) {
        const [ax,ay]=xy[idx[i]], [bx,by]=xy[idx[i+1]], [cx,cy]=xy[idx[i+2]];
        const minX=Math.max(0,Math.floor(Math.min(ax,bx,cx)));
        const maxX=Math.min(scale-1,Math.ceil(Math.max(ax,bx,cx)));
        const minY=Math.max(0,Math.floor(Math.min(ay,by,cy)));
        const maxY=Math.min(scale-1,Math.ceil(Math.max(ay,by,cy)));
        const area=(bx-ax)*(cy-ay) - (by-ay)*(cx-ax);
        if (!area) continue;
        const sign=Math.sign(area);
        for(let y=minY;y<=maxY;y++) {
            for(let x=minX;x<=maxX;x++) {
                const b1 = sign*((bx-ax)*(y+.5-ay) - (by-ay)*(x+.5-ax));
                if (b1<0) continue;
                const b2 = sign*((cx-bx)*(y+.5-by) - (cy-by)*(x+.5-bx));
                if (b2>=0 && b1+b2<=sign*area) tile[y*scale+x]=1;
            }
        }
    }
}
for(let t=0;t<columns*rows;t++) {
    tile.fill(0);
    project(['Linden','Ash','Maple','Elm'][t%4],(t*.83+.61)%3.14);
    if(t%3===0) project("Rosa", t, -.65, 1.43);
    if(t%3===2) project("Briar", 3*t, .73, 1.27);
    if(t%3===1) project("Osier", t*2, -.83, 1.71);
    if(t>3) project("Hips", 3*t, 1.85*(t%2?1:-1), 1.16);
    for(let y=0;y<size;y++) {
        let start = (y + Math.floor(t/columns)*size)*(width+1) + 1 + t%columns*size;
        for(let x=0;x<size;x++) {
            let count=0;
            for(let iy=0;iy<superpixels;iy++)
                for(let ix=0;ix<superpixels;ix++)
                    count+=tile[(y*superpixels+iy)*scale+x*superpixels+ix];
            pixels[start+x]=Math.round(255*Math.pow(count/(superpixels*superpixels),.62));
        }
    }
}
function chunk(type,bytes) {
    const out=Buffer.alloc(bytes.length+12);
    out.writeUInt32BE(bytes.length);
    out.write(type,4);
    bytes.copy(out,8);
    out.writeUInt32BE(crc32(out.subarray(4,-4)),out.length-4);
    return out;
}
const head=Buffer.alloc(13);
head.writeUInt32BE(width); head.writeUInt32BE(height,4); head[8]=8;
const png=Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",head),chunk("IDAT",deflateSync(pixels,{level:9})),chunk("IEND",Buffer.alloc(0))]);
fs.writeFileSync("memory/winter/firstlight/skyline.png",png);
