'use strict';
const $=id=>document.getElementById(id);
function group(id,names,select){
 const parent=$(id);
 names.forEach((name,i)=>{
  const b=document.createElement('button');
  b.textContent=name;
  b.onclick=()=>select(i);
  parent.append(b);
 });
}
function mark(id,n){Array.from($(id).children).forEach((b,i)=>b.setAttribute('aria-pressed',i===n?'true':'false'))}
const angles=['front','back','detail','tail'], labels=['正面','背面','细节','龙尾'];
let outfit=0,angle=0;
function dress(){
 const d=looks[outfit];
 $('dye').textContent=d.cn;$('thread').textContent=d.motif;$('memory').textContent=d.line;
 document.body.style.setProperty('--tone',d.color);
 const src='Gallery/'+d.id+'-'+angles[angle]+'.png';
 $('large').href=src;$('model').src=src;$('model').alt=d.cn+' · '+labels[angle];
 mark('swatches',outfit);mark('pov',angle);
}
document.querySelector('.views').id='pov';
group('pov',labels,i=>{angle=i;dress()});
group('swatches',looks.map(d=>d.cn),i=>{outfit=i;dress()});
looks.forEach((d,i)=>{const b=$('swatches').children[i];b.style.setProperty('--s',d.shade);b.style.setProperty('--c',d.color)});
dress();
group('layers',['零层','一层','二层','三层'],i=>{
 $('shine').src='Silvermoon/预览/逆鳞/Layer-'+i+'.png';$('shine').alt='逆鳞 '+i+' 层';mark('layers',i);
});
mark('layers',0);
let isClaw=true,tokens=0,charged=false;
function cue(message){
 $('orbs').replaceChildren();
 const total=isClaw?4:3;
 for(let i=0;i<total;i++){
  const orb=document.createElement('i');if(i<tokens)orb.className='lit';$('orbs').append(orb);
 }
 $('result').textContent=message;
 $('finisher').disabled=isClaw?!charged:tokens===0;
 $('hit').disabled=!isClaw&&(charged||!tokens);
}
function stance(){
 const on=$('relic').checked;
 $('duration').textContent='觉醒 '+(on?27:22)+' 秒';
 $('form').textContent=isClaw?'紫爪觉醒':'巨镰觉醒';
 $('trait').textContent=isClaw?'用轻击积累命中。每四次有效爪击恢复 3% 最大生命值，并存一颗紫心。留着紫心，等到贴近再接地面重击。':'重击向前放出月刃。觉醒时拥有三次月坠，先用满蓄攻击命中目标，可以强化下一次月坠。';
 $('special').textContent=on?(isClaw?'染血的紫龙牙':'破碎的黑月之心'):'无红色遗物';
 $('relicNote').textContent=on?(isClaw?'每四次有效命中再恢复 12% 最大精力。':'月刃伤害提高 20%，黑月冲击的范围扩大。'):'基础形态。勾选上方选项，对照红色遗物的效果。';
 $('actionNote').textContent=isClaw?'试着点四次有效爪击，再接地面重击。开场冲击与挥空不计。':'三颗紫晶代表三次月坠。比较直接落击和先满蓄命中的区别。';
 $('hit').textContent=isClaw?'有效爪击':'满蓄命中';
 $('finisher').textContent=isClaw?'地面重击':'施展月坠';
 mark('stances',isClaw?0:1);tokens=isClaw?0:3;charged=false;
 cue(isClaw?'0 / 4　还没有紫心。':'可用月坠 3 次。');
}
group('stances',['单持 · 紫爪','双持 · 巨镰'],i=>{isClaw=i===0;stance()});
$('hit').onclick=()=>{
 if(!isClaw){charged=true;cue('蓄力命中。下一次月坠已强化。');return}
 tokens=tokens%4+1;
 if(tokens===4){
  charged=true;
  cue('4 / 4　恢复 3% 最大生命值'+($('relic').checked?'和 12% 最大精力':'')+'。紫心已满，最多一颗。');
 }else cue(tokens+' / 4　'+(charged?'轻击保留紫心。':'继续积累有效命中。'));
};
$('finisher').onclick=()=>{
 if(isClaw){charged=false;if(tokens===4)tokens=0;cue('消耗一颗紫心，发动龙血裂爪。')}
 else{tokens--;const label=charged?'强化月坠':'普通月坠';charged=false;cue(label+'。剩余 '+tokens+' 次。'+(!tokens?'重置可再次演练。':''))}
};
$('relic').onchange=stance;$('reset').onclick=stance;stance();
let chapter=0,english=false;
function tale(){
 const b=book[english?'engus':'zhocn'];
 $('folio').textContent='0'+(chapter+1)+'　 /　 04';
 $('ch').textContent=b.titles[chapter];$('text').textContent=b.pages[chapter];
 $('voice').textContent=lines[english?'en':'zh'][chapter];
 $('lang').textContent=english?'中文':'English';$('lang').lang=english?'zh-CN':'en';
 $('scene').src='Story/folio/stroke-'+(chapter+1)+'.png';$('scene').alt=b.titles[chapter];
 $('text').parentElement.lang=english?'en':'zh-CN';mark('chapters',chapter);
}
group('chapters',['01','02','03','04'],i=>{chapter=i;tale()});
$('lang').onclick=()=>{english=!english;tale()};tale();
const navLinks=[...document.querySelectorAll('nav a')];
function track(){
 let active=navLinks[0];
 for(const link of navLinks)if(document.querySelector(link.hash).getBoundingClientRect().top<innerHeight*.36)active=link;
 if(document.documentElement.scrollHeight-innerHeight-scrollY<3)active=navLinks.at(-1);
 for(const a of navLinks)a.setAttribute('aria-current',a===active?'true':'false')
}
addEventListener('scroll',track,{passive:true});track();

