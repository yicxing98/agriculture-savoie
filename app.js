'use strict';
const features=window.SAVOIE_DATA;
const $=id=>document.getElementById(id);
const fmt=(x,d=0)=>new Intl.NumberFormat('fr-FR',{minimumFractionDigits:d,maximumFractionDigits:d}).format(x);
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const normalize=s=>String(s).normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
const props=features.map(f=>f.properties);
const byCode=new Map(props.map(p=>[p.code_insee,p]));
const totals=props.reduce((r,p)=>({area:r.area+p.surface_agricole_ha,land:r.land+p.surface_commune_ha,parcels:r.parcels+p.nombre_parcelles}),{area:0,land:0,parcels:0});
totals.share=100*totals.area/totals.land;
$('metric-count').textContent=fmt(props.length);
$('metric-area').textContent=fmt(totals.area)+' ha';
$('metric-share').textContent=fmt(totals.share,1)+' %';
$('metric-parcels').textContent=fmt(totals.parcels);
const colors=['#e7f0dd','#c9dda9','#9cc983','#6aa966','#3d8556','#145940'];
const cfg={
  taux_agricole_pct:{label:'Part agricole',unit:'%',thresholds:[10,20,30,40,50],labels:['< 10','10–20','20–30','30–40','40–50','≥ 50'],digits:2},
  surface_agricole_ha:{label:'Surface RPG',unit:'ha',thresholds:[100,250,500,1000,2500],labels:['< 100','100–250','250–500','500–1 000','1 000–2 500','≥ 2 500'],digits:2},
  nombre_parcelles:{label:'Parcelles',unit:'',thresholds:[50,100,250,500,1000],labels:['< 50','50–100','100–250','250–500','500–1 000','≥ 1 000'],digits:0}
};
let indicator='taux_agricole_pct',selected=null,hovered=null,query='',sortKey='surface_agricole_ha',descending=true,page=0,pageSize=10;
const canvas=$('map'),ctx=canvas.getContext('2d'),wrap=$('map-wrap'),tooltip=$('tooltip');
const polygons=f=>f.geometry.type==='Polygon'?[f.geometry.coordinates]:f.geometry.coordinates;
let minx=Infinity,miny=Infinity,maxx=-Infinity,maxy=-Infinity;
for(const f of features)for(const poly of polygons(f))for(const ring of poly)for(const [x,y] of ring){minx=Math.min(minx,x);miny=Math.min(miny,y);maxx=Math.max(maxx,x);maxy=Math.max(maxy,y)}
const extent={w:(maxx-minx)/1000,h:(maxy-miny)/1000};
const local=([x,y])=>[(x-minx)/1000,(maxy-y)/1000];
const paths=features.map(f=>{
 const path=new Path2D();let l=Infinity,r=-Infinity,t=Infinity,b=-Infinity;let biggest=0,center=null;
 for(const poly of polygons(f)){
  for(const ring of poly){ring.forEach((v,i)=>{const [x,y]=local(v);if(i===0)path.moveTo(x,y);else path.lineTo(x,y);l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y)});path.closePath()}
  const ring=poly[0], xy=ring.map(local);let a=0,cx=0,cy=0;
  for(let i=0;i<xy.length-1;i++){const [x1,y1]=xy[i],[x2,y2]=xy[i+1],cr=x1*y2-x2*y1;a+=cr;cx+=(x1+x2)*cr;cy+=(y1+y2)*cr}
  if(Math.abs(a)>biggest){biggest=Math.abs(a);center=[cx/(3*a),cy/(3*a)]}
 }
 return {p:f.properties,path,bbox:[l,t,r,b],center:center||[(l+r)/2,(t+b)/2]};
});
const pathByCode=new Map(paths.map(p=>[p.p.code_insee,p]));
const hitContext=document.createElement('canvas').getContext('2d');
let W=0,H=0,dpr=1,base=1,zoom=1,panX=0,panY=0;
const mapScale=()=>base*zoom;
function origin(){return [(W-extent.w*mapScale())/2+panX,(H-extent.h*mapScale())/2+panY]}
function colorFor(p){let idx=cfg[indicator].thresholds.findIndex(n=>p[indicator]<n);return colors[idx<0?5:idx]}
function draw(){
 if(!W||!H)return;
 ctx.setTransform(dpr,0,0,dpr,0,0);ctx.clearRect(0,0,W,H);
 const [ox,oy]=origin(),s=mapScale();ctx.save();ctx.translate(ox,oy);ctx.scale(s,s);
 ctx.lineWidth=.72/s;ctx.strokeStyle='#f8fbf6';
 for(const item of paths){ctx.fillStyle=colorFor(item.p);ctx.fill(item.path,'evenodd');ctx.stroke(item.path)}
 if(hovered&&hovered!==selected){const item=pathByCode.get(hovered);ctx.strokeStyle='#183f30';ctx.lineWidth=1.6/s;ctx.stroke(item.path)}
 if(selected){const item=pathByCode.get(selected);ctx.strokeStyle='#fff';ctx.lineWidth=4.4/s;ctx.stroke(item.path);ctx.strokeStyle='#1b382b';ctx.lineWidth=2.2/s;ctx.stroke(item.path)}
 ctx.restore();
 const labelNames=['Chambéry','Albertville','Aix-les-Bains','Moûtiers','Saint-Jean-de-Maurienne','Bourg-Saint-Maurice','Val-Cenis'];
 const placed=[];
 ctx.font=(zoom>1.5?'600 11px':'600 10px')+' system-ui,sans-serif';ctx.textAlign='center';ctx.textBaseline='middle';
 for(const p of paths.filter(a=>labelNames.includes(a.p.nom_officiel)||a.p.code_insee===selected)){
   const x=ox+p.center[0]*s,y=oy+p.center[1]*s;let name=p.p.nom_officiel;
   if(x<40||x>W-40||y<20||y>H-25)continue;
   if(placed.some(q=>Math.abs(q[0]-x)<75&&Math.abs(q[1]-y)<18)&&p.p.code_insee!==selected)continue;
   placed.push([x,y]);ctx.lineWidth=3.3;ctx.strokeStyle='#f6faf3';ctx.strokeText(name,x,y);ctx.fillStyle='#244e39';ctx.fillText(name,x,y);
 }
 const choices=[.5,1,2,5,10,20,50,100];const km=choices.reduce((a,b)=>Math.abs(a*s-75)<Math.abs(b*s-75)?a:b);
 $('scale-label').textContent=fmt(km,km<1?1:0)+' km';$('scale-bar').style.width=(km*s)+'px';
}
function resize(){const rect=wrap.getBoundingClientRect();W=rect.width;H=rect.height;dpr=Math.max(1,window.devicePixelRatio||1);canvas.width=Math.round(W*dpr);canvas.height=Math.round(H*dpr);base=Math.min((W-70)/extent.w,(H-65)/extent.h);draw()}
new ResizeObserver(resize).observe(wrap);
function zoomTo(z,x=W/2,y=H/2){const [ox,oy]=origin(),lx=(x-ox)/mapScale(),ly=(y-oy)/mapScale();zoom=Math.max(1,Math.min(7,z));if(zoom===1){panX=0;panY=0}else{panX=x-lx*mapScale()-(W-extent.w*mapScale())/2;panY=y-ly*mapScale()-(H-extent.h*mapScale())/2}draw()}
function reset(){zoom=1;panX=panY=0;draw()}
$('zoom-in').onclick=()=>zoomTo(zoom*1.35);$('zoom-out').onclick=()=>zoomTo(zoom/1.35);$('reset-map').onclick=reset;
canvas.addEventListener('keydown',e=>{if(['+','=','-','0'].includes(e.key)){e.preventDefault();if(e.key==='0')reset();else zoomTo(e.key==='-'?zoom/1.35:zoom*1.35)}});
canvas.addEventListener('wheel',e=>{if(!e.ctrlKey&&!e.metaKey)return;e.preventDefault();const r=canvas.getBoundingClientRect();zoomTo(zoom*(e.deltaY<0?1.12:.89),e.clientX-r.left,e.clientY-r.top)},{passive:false});
function hit(x,y){const [ox,oy]=origin(),s=mapScale();const lx=(x-ox)/s,ly=(y-oy)/s;for(const item of paths){const [l,t,r,b]=item.bbox;if(lx<l||lx>r||ly<t||ly>b)continue;if(hitContext.isPointInPath(item.path,lx,ly,'evenodd'))return item.p}return null}
let drag=null;
function hideTooltip(){tooltip.style.display='none'}
function point(e){const r=canvas.getBoundingClientRect();return [e.clientX-r.left,e.clientY-r.top]}
canvas.addEventListener('pointerdown',e=>{const [x,y]=point(e);drag={x,y,px:panX,py:panY,moved:false};canvas.setPointerCapture(e.pointerId);hideTooltip()});
canvas.addEventListener('pointermove',e=>{const [x,y]=point(e);if(drag){if(Math.hypot(x-drag.x,y-drag.y)>4)drag.moved=true;if(drag.moved&&zoom>1){panX=drag.px+x-drag.x;panY=drag.py+y-drag.y;canvas.classList.add('dragging');draw()}return}
 const p=hit(x,y),code=p?.code_insee??null;if(hovered!==code){hovered=code;draw()}if(!p){hideTooltip();return}
 tooltip.innerHTML='<strong>'+esc(p.nom_officiel)+'</strong><span>'+cfg[indicator].label+' : '+formatValue(p[indicator])+'</span>';tooltip.style.display='block';tooltip.style.left=Math.min(x+15,W-tooltip.offsetWidth-8)+'px';tooltip.style.top=Math.max(7,Math.min(y+15,H-tooltip.offsetHeight-8))+'px';
});
canvas.addEventListener('pointerup',e=>{const [x,y]=point(e);if(drag&&!drag.moved){const p=hit(x,y);if(p)select(p.code_insee)}drag=null;canvas.classList.remove('dragging')});
canvas.addEventListener('pointercancel',()=>{drag=null;canvas.classList.remove('dragging')});
canvas.addEventListener('pointerleave',()=>{hovered=null;hideTooltip();draw()});
function formatValue(v){const c=cfg[indicator];return fmt(v,c.digits)+(c.unit?' '+c.unit:'')}
function select(code,focus=false){selected=code;$('map-search').value='';$('search-results').classList.remove('open');renderDetail();renderTable();if(focus)focusCommune();draw()}
function focusCommune(){if(!selected)return;const item=pathByCode.get(selected),[l,t,r,b]=item.bbox;zoom=Math.max(1,Math.min(6,Math.min((W-130)/Math.max(r-l,2),(H-120)/Math.max(b-t,2))/base));const [x,y]=item.center;panX=W/2-x*mapScale()-(W-extent.w*mapScale())/2;panY=H/2-y*mapScale()-(H-extent.h*mapScale())/2;draw()}
$('clear-selection').onclick=()=>{select(null);reset()};
function renderDetail(){const p=selected?byCode.get(selected):null;const title=p?p.nom_officiel:'Savoie';const code=p?'Code INSEE : '+p.code_insee:'Département 73 · 273 communes';const share=p?p.taux_agricole_pct:totals.share,area=p?p.surface_agricole_ha:totals.area,land=p?p.surface_commune_ha:totals.land,parcels=p?p.nombre_parcelles:totals.parcels;
 $('detail').innerHTML='<div class="detail-top"><div><h3>'+esc(title)+'</h3><div class="code">'+esc(code)+'</div></div><span style="font-size:12px;color:#6b8772">2025</span></div><div class="label">Part des surfaces RPG</div><div class="value">'+fmt(share,2)+' %</div><div class="bar"><i style="width:'+Math.max(0,Math.min(100,share))+'%"></i></div><div class="sub">'+fmt(area,2)+' ha sur '+fmt(land,2)+' ha</div><div class="detail-cols"><div><span>Surface RPG</span><b>'+fmt(area,2)+' ha</b></div><div><span>'+(p?'Parcelles':'Comptages cumulés')+'</span><b>'+fmt(parcels)+'</b></div></div>'+(p?'<button id="focus-commune">Localiser sur la carte</button>':'');
 if(p)$('focus-commune').onclick=focusCommune;
}
function renderLegend(){$('legend').innerHTML='<b>'+esc(cfg[indicator].unit||'Nombre')+'</b>'+cfg[indicator].labels.map((l,i)=>'<span class="legend-item"><i class="swatch" style="background:'+colors[i]+'"></i>'+esc(l)+'</span>').join('')}
function renderRanking(){const sorted=[...props].sort((a,b)=>b[indicator]-a[indicator]).slice(0,5),max=sorted[0][indicator];$('rank-title').textContent=indicator==='taux_agricole_pct'?'Top 5 · part agricole':indicator==='surface_agricole_ha'?'Top 5 · surface RPG':'Top 5 · nombre de parcelles';$('ranking').innerHTML=sorted.map(p=>'<button data-commune="'+p.code_insee+'"><div class="rank-row"><span>'+esc(p.nom_officiel)+'</span><b>'+formatValue(p[indicator])+'</b></div><div class="rank-bar"><span style="width:'+(100*p[indicator]/max)+'%"></span></div></button>').join('');$('ranking').querySelectorAll('button').forEach(b=>b.onclick=()=>select(b.dataset.commune,true))}
$('indicator').onchange=e=>{indicator=e.target.value;renderLegend();renderRanking();draw()};
$('map-search').oninput=e=>{const q=normalize(e.target.value.trim());const list=q?props.filter(p=>normalize(p.nom_officiel).includes(q)||p.code_insee.includes(q)).sort((a,b)=>a.nom_officiel.localeCompare(b.nom_officiel,'fr')).slice(0,10):[];const r=$('search-results');r.innerHTML=list.map(p=>'<button data-code="'+p.code_insee+'">'+esc(p.nom_officiel)+' · '+p.code_insee+'</button>').join('')||(q?'<div style="padding:10px;font-size:13px">Aucun résultat</div>':'');r.classList.toggle('open',!!q);r.querySelectorAll('button').forEach(b=>b.onclick=()=>select(b.dataset.code,true))};
$('map-search').onkeydown=e=>{if(e.key==='Enter'){e.preventDefault();$('search-results').querySelector('button')?.click()}if(e.key==='Escape')$('search-results').classList.remove('open')};
document.addEventListener('click',e=>{if(!e.target.closest('.search-box'))$('search-results').classList.remove('open')});
function renderTable(){const q=normalize(query);const list=props.filter(p=>normalize(p.nom_officiel).includes(q)||p.code_insee.includes(q)).sort((a,b)=>{const x=a[sortKey],y=b[sortKey];return (typeof x==='number'?x-y:x.localeCompare(y,'fr'))*(descending?-1:1)});const count=list.length;const pages=Math.max(1,Math.ceil(count/pageSize));page=Math.min(page,pages-1);const start=page*pageSize,end=Math.min(count,start+pageSize);$('table-count').textContent=fmt(count)+' commune'+(count===1?'':'s');$('pagination-info').textContent=count?(start+1)+'–'+end+' sur '+count:'Aucun résultat';$('previous-page').disabled=page===0;$('next-page').disabled=page>=pages-1;
 $('table-body').innerHTML=list.slice(start,end).map(p=>'<tr'+(p.code_insee===selected?' class="active"':'')+'><td>'+p.code_insee+'</td><td><button data-code="'+p.code_insee+'">'+esc(p.nom_officiel)+'</button></td><td class="num">'+fmt(p.surface_commune_ha,2)+'</td><td class="num">'+fmt(p.surface_agricole_ha,2)+'</td><td class="num">'+fmt(p.taux_agricole_pct,2)+'<span class="pill-track"><i style="width:'+p.taux_agricole_pct+'%"></i></span></td><td class="num">'+fmt(p.nombre_parcelles)+'</td></tr>').join('')||'<tr><td colspan="6" style="padding:25px;text-align:center">Aucune commune trouvée.</td></tr>';
 $('table-body').querySelectorAll('button').forEach(b=>b.onclick=()=>{select(b.dataset.code,true);$('carte').scrollIntoView({behavior:matchMedia('(prefers-reduced-motion: reduce)').matches?'auto':'smooth'})});document.querySelectorAll('th button[data-sort]').forEach(b=>{b.textContent=b.textContent.replace(/ [↑↓]$/,'')+(b.dataset.sort===sortKey?(descending?' ↓':' ↑'):'');b.closest('th').setAttribute('aria-sort',b.dataset.sort===sortKey?(descending?'descending':'ascending'):'none')});
}
$('table-search').oninput=e=>{query=e.target.value;page=0;renderTable()};$('page-size').onchange=e=>{pageSize=Number(e.target.value);page=0;renderTable()};$('previous-page').onclick=()=>{page--;renderTable()};$('next-page').onclick=()=>{page++;renderTable()};document.querySelectorAll('th button[data-sort]').forEach(b=>b.onclick=()=>{const k=b.dataset.sort;if(k===sortKey)descending=!descending;else{sortKey=k;descending=typeof props[0][k]==='number'}page=0;renderTable()});
renderDetail();renderLegend();renderRanking();renderTable();resize();
