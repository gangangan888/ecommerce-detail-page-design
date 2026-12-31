// Local editable SVG frames only. Requires playwright and sharp.
const fs = require('node:fs')
const path = require('node:path')
const { chromium } = require('playwright')
const sharp = require('sharp')
const [file, width, sizes, output, mode] = process.argv.slice(2)
const W = Number(width), heights = (sizes || '').split(',').map(Number)
const H = heights.reduce((a,b)=>a+b,0)
const check = (ok, msg) => { if (!ok) throw Error(msg) }

async function run() {
  check(output && [W,...heights].every(n=>Number.isSafeInteger(n)&&n>0) && ['preview','split'].includes(mode),
        'Usage: node frame.cjs page.svg WIDTH H1,H2,... new-directory preview|split')
  check(!fs.existsSync(output), 'Use a new version directory')
  const source = fs.readFileSync(file,'utf8')
  check(!/<!DOCTYPE|<!ENTITY/i.test(source),'Unexpected declarations')
  const browser = await chromium.launch(process.env.FRAME_BROWSER === 'chromium' ? {} : { channel: process.env.FRAME_BROWSER || 'msedge' })
  let image, slices
  try {
    const p = await browser.newPage({viewport:{width:W,height:Math.min(H,1100)},deviceScaleFactor:1})
    await p.route('**/*',r=>r.abort())
    await p.setContent(`<meta http-equiv="Content-Security-Policy" content="default-src 'none';style-src 'unsafe-inline'"><style>body{margin:0}svg{display:block}</style>`)
    const errors = await p.evaluate(async ({source,W,H,heights})=>{
      const root = new DOMParser().parseFromString(source,'image/svg+xml').documentElement
      if (!(root instanceof SVGSVGElement) || root.querySelector('parsererror')) throw Error('Invalid SVG')
      for (const el of [root,...root.querySelectorAll('*')]) {
        if (!/^(svg|title|desc|defs|linearGradient|radialGradient|stop|clipPath|mask|pattern|g|path|rect|circle|ellipse|line|polyline|polygon|text|tspan)$/.test(el.localName) ||
          [...el.attributes].some(a=>/^on|href$/i.test(a.name))) throw Error('Unsupported SVG element or attribute: '+el.localName)
      }
      document.body.append(root)
      await document.fonts.ready
      const r=root.getBoundingClientRect()
      if(r.width!==W||r.height!==H||root.getAttribute('viewBox')!=='0 0 '+W+' '+H) throw Error('Width, height or viewBox mismatch')
      const errors=[], boxes=[]
      let y=0
      const cuts=heights.map(h=>y+=h).slice(0,-1)
      for(const t of root.querySelectorAll('text')) {
        const b=t.getBoundingClientRect(), label=t.id || t.textContent.slice(0,18)
        const [x,y,w,h]=(t.dataset.box||'').trim().split(/\s+/).map(Number)
        if(![x,y,w,h].every(Number.isFinite)||w<=0||h<=0||b.width<=0||b.height<=0||
          b.left<Math.max(0,x)-0.5||b.top<Math.max(0,y)-0.5||b.right>Math.min(W,x+w)+0.5||b.bottom>Math.min(H,y+h)+0.5)
          errors.push('Text overflow or invalid data-box: '+label)
        if(cuts.some(c=>b.top<c&&c<b.bottom)) errors.push('Text crosses cut: '+label)
        if(t.dataset.overlap!=='allow') {
          for(const [other,a] of boxes) if(b.left<a.right&&b.right>a.left&&b.top<a.bottom&&b.bottom>a.top)
            errors.push('Overlap: '+label+' / '+other)
          boxes.push([label,b])
        }
      }
      return errors
    },{source,W,H,heights})
    check(!errors.length,errors.join('\n'))
    image=await p.screenshot({fullPage:true,omitBackground:true})
    slices=await p.evaluate(heights=>{
      const svg=document.querySelector('svg')
      let y=0
      return heights.map(h=>{
        const outer=document.createElementNS(svg.namespaceURI,'svg')
        const w=svg.width.baseVal.value
        outer.setAttribute('width',w)
        outer.setAttribute('height',h)
        outer.setAttribute('viewBox',[0,y,w,h].join(' '))
        outer.setAttribute('overflow','hidden')
        outer.append(svg.cloneNode(true))
        y+=h
        return new XMLSerializer().serializeToString(outer)
      })
    },heights)
  } finally {await browser.close()}
  const {width:w,height:h}=await sharp(image).metadata()
  check(w===W&&h===H,'Rendered dimensions mismatch')
  fs.mkdirSync(output,{recursive:true})
  const out=name=>path.join(output,name)
  fs.writeFileSync(out('full.png'),image)
  if(mode==='preview') return
  let top=0
  const whole=await sharp(image).ensureAlpha().raw().toBuffer()
  for (const [i,height] of heights.entries()) {
    const id=String(i+1).padStart(2,'0')
    const save=(y,h,name)=>sharp(image).extract({left:0,top:y,width:W,height:h}).png().toFile(out(name))
    await save(top,height,id+'.png')
    const data=await sharp(out(id+'.png')).ensureAlpha().raw().toBuffer()
    check(data.equals(whole.subarray(top*W*4,(top+height)*W*4)), 'Slice pixel mismatch: '+id)
    fs.writeFileSync(out(id+'.svg'),slices[i])
    const before=Math.min(heights[i-1]||0,Math.round(W/4))
    const after=Math.min(heights[i+1]||0,Math.round(W/4))
    await save(top-before,height+before+after,id+'-context.png')
    top+=height
  }
  check(top===H,'Incomplete slices')
  console.log(heights.length+' slices verified, '+W+' x '+H)
}
run().catch(e=>{console.error(e.message);process.exitCode=1})
