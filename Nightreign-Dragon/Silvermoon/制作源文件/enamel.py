"""Moonlight and relief maps, generated from analytic curves and packed into the model."""
import bpy
from math import pi
import numpy as np
from looms import smooth
def image_data(name,arr,raw=False):
    old=bpy.data.images.get(name)
    if old:return old
    H,W,C=arr.shape
    im=bpy.data.images.new(name,width=W,height=H,alpha=False,float_buffer=False)
    im.colorspace_settings.name='Non-Color' if raw else 'sRGB'
    buf=np.ones((H,W,4),np.float32)
    buf[:,:,:3]=np.clip(arr,0.,1.)
    im.pixels.foreach_set(buf.ravel())
    im.file_format='PNG';im.update();im.pack()
    return im
def field(w,h):
    return np.meshgrid((np.arange(w,dtype='f4')+.5)/w,(np.arange(h,dtype='f4')+.5)/h)
def color(h):
    return np.array([int(h[i:i+2],16)/255. for i in (0,2,4)],np.float32)
def gradient(t,stops):
    pos,cols=zip(*[(a,color(b)) for a,b in stops])
    return np.stack([np.interp(t,pos,c) for c in np.array(cols).T],axis=-1).astype('f4')
def mix(rgb,c,x):
    return rgb+(color(c)-rgb)*np.clip(x,0,1)[:,:,None]
def fragment(section,high):
    # Surface coordinates across the front and reverse converge on the same polished edge.
    W,H=(384,1280) if high else (224,768)
    u,v=field(W,H);ns=14 if high else 9
    dist=np.clip(np.minimum(u,(ns-1)/ns-u)*ns,0,None)
    mapping=[0,.045,.197,.39,.78,.955,1] if high else [0,.13,.38,.88,1]
    x=np.interp(dist,np.arange(len(mapping)),mapping).astype('f4')
    rail=[0,.342,.655,1.]
    t=rail[section-1]+v*(rail[section]-rail[section-1])
    # A clear bevel, shaded crown and lavender pavilion. Veins span all three separate crystals.
    base=gradient(x,[(0,'D19EEB'),(.035,'8250A7'),(.128,'572880'),(.345,'7239A5'),(.54,'8B4DBC'),(.75,'9D5FD5'),(.95,'BE8AEC'),(1,'F2DCFF')])
    mood=.88+.115*np.sin(57.*t-1.8*x)+.068*np.sin(14.7*t-.8*x)+.046*np.cos(98*t+1.9*x)
    mood+=.027*np.sin(197.*t-12.*x+.81*np.sin(42.*t))
    base*=mood[:,:,None]
    # Each streak is an individually placed internal facet. The pale core stays very narrow.
    veins=[(.013,.76,.205,.16,.24),(.135,.16,.259,.84,.38),(.21,.96,.305,.12,.38),
           (.25,.07,.338,.96,.42),(.315,.94,.442,.05,.59),(.346,.23,.515,.97,.62),
           (.409,.02,.516,.97,.86),(.423,.63,.489,.08,.53),(.514,.97,.59,.02,.73),
           (.537,.95,.664,.21,.82),(.569,.02,.712,.8,.76),(.607,.07,.744,.94,.43),
           (.671,.23,.761,.96,.91),(.728,.02,.764,.96,.68),(.713,.71,.832,.12,.42),
           (.776,.91,.906,.48,.42),(.846,.07,.97,.9,.69),(.909,.9,.957,.11,.51)]
    for i,(t0,x0,t1,x1,gain) in enumerate(veins):
        a=(t-t0)/(t1-t0);q=x-x0-a*(x1-x0)
        gate=smooth((a+.028)*7)*smooth((1.04-a)*5.5)
        z=gate*gain
        width=.008+.004*(i%3)
        ray=np.exp(-np.abs(q)/width)*.79+np.exp(-np.abs(q)/.085)*.17
        f=z*ray
        base=mix(base,'F7DFFF',f)
        # Internal reflection on one side of the cut.
        sh=z*np.exp(-np.abs(q)/(.11+.05*(i%4)))*.27
        base=mix(base,'D8A0FF' if i%3 else '57218E',sh*(q*(-1 if i%2 else 1)>0))
    for t0,v0,s,gain in [(.226,.3,.013,.46),(.431,.61,.011,.38),(.515,.928,.0068,.75),(.582,.82,.008,.33),(.754,.87,.009,.48),(.881,.39,.012,.36)]:
        d=((t-t0)/s)**2+((x-v0)/(.112 if t0>.3 else .17))**2
        base=mix(base,'F9DCFF',np.exp(-d)*gain)
    base=mix(base,'EFDAFF',smooth((x-.942)/.057)*.72)
    return image_data('Moon-%d-%s.png'%(section,'HD' if high else 'RT'),base)
def relief(kind):
    # Low-poly scales use the same alternating pointed courses, with a baked tangent relief.
    body=kind=='mantle'
    u,v=field(512,768 if body else 512)
    if body:
        u0=np.interp(u,np.arange(9)/8,[0,.12,.48,.8,1,.83,.41,.12,0]).astype('f4')
        s=u0*4.8+.19*v+.35
        t=v*13.52-.36
    else:
        u0=u
        s=u*8.+v*1.17
        t=(1-v)*6.8
    # The rounded head of each shield shades the base of the next one.
    z=np.zeros_like(t)-10;rgb=np.zeros((*u.shape,3),'f4')
    for k in range(-2,2):
        row=np.floor(t)+k
        c=s-.5*(row%2.)
        ix=np.floor(c);b=(c-ix-.5)*2.
        cut=1.29-.54*np.abs(b)**1.65
        y=t-row
        valid=(y>=0)&(y<=cut)
        h=.18+.48*y+.53*(1-b*b)*np.sin(np.clip(y/cut,0,1)*pi*.79)
        local=np.where(valid,h,-11.)
        keep=(local>z)
        z=np.maximum(z,local)
        phase=(np.sin(ix*3.7+row*3.1)+np.cos(ix*1.7-row*4.5))*.075
        val=.27+.54*(1-np.abs(b)**1.76)*smooth(y*1.45)+phase
        col=gradient(val,[(0,'100C22'),(.39,'281533'),(.64,'442650'),(.84,'68437B'),(1,'9661A7')])
        col=mix(col,'BD97B5',.8*np.exp(-np.abs(cut-y)*44))
        col=mix(col,'24142C',smooth((np.abs(b)-.8)*5)*.74)
        rgb[keep]=col[keep]
    if body:rgb=mix(rgb,'C9B6BC',.81*smooth((np.abs(u0-.5)-.459)*29))
    dy,dx=np.gradient(z)
    n=np.stack((-dx*6.,-dy*8.,np.ones_like(dx)),axis=-1)
    n=n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-8)
    return image_data(kind+'-albedo.png',rgb),image_data(kind+'-normal.png',.5+.5*n,True)
def texture(tree,im,loc):
    tex=tree.nodes.new('ShaderNodeTexImage');tex.location=loc;tex.image=im
    tex.interpolation='Linear';tex.extension='EXTEND';tex.label=im.name
    return tex
def moon_material(section,lod,full,root):
    mat=bpy.data.materials.new('Crystal %02d  |  Moonlight'%section)
    if not mat.node_tree:mat.use_nodes=True
    mat.diffuse_color=(.35,.12,.71,1.)
    mat['silvermoon_surface']='Moonlight';mat['moon_segment']=section
    nt=mat.node_tree;p=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    t=texture(nt,fragment(section,lod==0),(-570,240))
    nt.links.new(t.outputs['Color'],p.inputs['Base Color'])
    nt.links.new(t.outputs['Color'],p.inputs['Emission Color'])
    p.inputs['Roughness'].default_value=.228;p.inputs['Metallic'].default_value=.25
    p.inputs['IOR'].default_value=1.56
    p.inputs['Specular IOR Level'].default_value=.28
    p.inputs['Coat Weight'].default_value=.26;p.inputs['Coat Roughness'].default_value=.162
    p.inputs['Transmission Weight'].default_value=.09 if full else .0
    inp=p.inputs['Emission Strength'];inp.default_value=.28
    if full:
        fc=inp.driver_add('default_value');driver=fc.driver;driver.type='SCRIPTED'
        var=driver.variables.new();var.name='charge';var.type='SINGLE_PROP'
        var.targets[0].id_type='OBJECT';var.targets[0].id=root
        var.targets[0].data_path='["moon_charge"]'
        driver.expression='0.28 + 2.75 * (charge >= %d)'%(4-section)
    return mat
def plum_material(kind):
    mat=bpy.data.materials.new('Dragon scales  |  '+kind)
    mat.diffuse_color=(.065,.028,.085,1.)
    mat['silvermoon_surface']='Scales'
    if not mat.node_tree:mat.use_nodes=True
    nt=mat.node_tree;p=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    col,normal=relief(kind);t=texture(nt,col,(-600,250));n=texture(nt,normal,(-820,-110))
    nt.links.new(t.outputs[0],p.inputs['Base Color'])
    b=nt.nodes.new('ShaderNodeNormalMap');b.location=(-430,-135)
    b.inputs['Strength'].default_value=.8
    nt.links.new(n.outputs[0],b.inputs['Color']);nt.links.new(b.outputs[0],p.inputs['Normal'])
    p.inputs['Roughness'].default_value=.365;p.inputs['Metallic'].default_value=.42
    p.inputs['Coat Weight'].default_value=.16
    return mat

def jewel_texture(detailed):
    # A shared, hand-placed set of internal facets, streaks and reflected glints.
    u,v=field(768 if detailed else 384,640 if detailed else 384)
    face=np.mod(2*u,1.)
    w=(face-.5)*2
    t=np.interp(v,np.linspace(0,1,8 if detailed else 4),[0,.215,.42,.495,.507,.5575,.79,1.] if detailed else [0,.488,.512,1.]).astype('f4')
    x=np.sin(w*pi*.5)
    base=gradient(t,[(0.,'E6A8FF'),(.13,'7838BD'),(.28,'462079'),(.42,'6932A4'),(.490,'9944CE'),(.51,'7439A4'),(.63,'532170'),(.79,'7733B3'),(.97,'D994FC'),(1.,'FFD3FF')])
    val=.89+.093*np.sin(19*x+11*t+.6*np.sin(5*t))+.106*np.sin(12*x-18*t)
    sr=np.sign(w)
    val+=np.where(t<.49,.15*sr,-.09*sr)
    val+=.056*np.cos(t*69.+x*17.)+.027*np.sin(120*t-x*47.4)
    val+=.10*np.sin(6.3*x+4.2*t)
    val-=.11*np.abs(x)
    base*=val[:,:,None]
    q=np.maximum(.022,np.minimum(2*t,2-2*t))
    # Reflective ridges have different widths. The little star is inside the central cut.
    for x0,t0,x1,t1,width,gain in [
        (-.97,.495,.08,.505,.0023,.89),(-.25,.496,1.,.49,.0024,.85),
        (-.9,.485,-.31,.245,.0056,.74),(-.57,.41,.04,.505,.003,.52),(.07,.519,.64,.39,.0042,.67),
        (.51,.68,.03,.785,.0026,.67),(.1,.5,.73,.78,.006,.59),
        (-.83,.53,-.08,.83,.004,.43),(-.88,.57,-.04,.7,.005,.75),(-.32,.38,.88,.33,.004,.42)]:
        m=(w-x0)/(x1-x0)
        diff=t-(t0+(t1-t0)*m)
        mask=smooth((m+.02)*10)*smooth((1.06-m)*8)
        base=mix(base,'E8C2FF',gain*mask*(np.exp(-np.abs(diff)/width)+.2*np.exp(-np.abs(diff)/.039)))
    for ix in range(5):
        edge=np.abs(face-ix*.25)
        factor=1 if ix==2 else (.88 if ix==0 or ix==4 else .55)
        base=mix(base,'F5CFFF',factor*(.66*np.exp(-edge/.004)+.23*np.exp(-edge/.031)))
    for x0,y0,a,b,power in [(-.081,.511,.091,.025,.72),(.052,.744,.072,.065,.82),(-.49,.309,.087,.065,.43),(.57,.579,.082,.048,.8),(-.05,.062,.46,.065,.45)]:
        base=mix(base,'F4C4FF',power*np.exp(-((x-x0)/a)**2-((t-y0)/b)**2))
    base=mix(base,'F8DBFF',.22*smooth((.05-q)*20))
    return image_data('Amethyst-'+('Crown' if detailed else 'Finial')+'.png',base)
def jewel_material(detailed,full):
    mat=bpy.data.materials.new('Dragonheart' if detailed else 'Amethyst point')
    if not mat.node_tree:mat.use_nodes=True
    nt=mat.node_tree
    p=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    mat['silvermoon_surface']='Dragonheart'
    mat.diffuse_color=(.27,.073,.57,1.)
    tex=texture(nt,jewel_texture(detailed),(-591,221))
    nt.links.new(tex.outputs['Color'],p.inputs['Base Color'])
    nt.links.new(tex.outputs['Color'],p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value=.34
    p.inputs['Roughness'].default_value=.184;p.inputs['Metallic'].default_value=.22
    p.inputs['Specular IOR Level'].default_value=.26
    p.inputs['IOR'].default_value=1.61
    p.inputs['Coat Weight'].default_value=.235;p.inputs['Coat Roughness'].default_value=.114
    p.inputs['Transmission Weight'].default_value=.096 if full else 0.
    return mat
def horn_finish(kind):
    spins={'Spiral horn':4.36,'Northern tine':2.25,'Eastern tine':1.65}[kind]
    u,v=field(384,1536 if spins>4 else 768)
    f=np.mod((u+spins*v+(.45/(2*pi) if spins>4 else 0.))*3.+.5,1.)-.5
    t=np.abs(f)
    ivory=gradient(t,[(0.,'F2E7E5'),(.075,'F6ECEB'),(.187,'E7D8D6'),(.265,'DCC8C6'),(.385,'C9B4B4'),(.468,'B69C9E'),(.5,'947983')])
    val=.99+.021*np.cos(f*44+v*13)+.015*np.sin(f*128-18*v)+.011*np.sin(179*f+4.75*np.cos(28*v))
    ivory*=val[:,:,None]
    ivory=mix(ivory,'F0D6AD',.58*np.exp(-np.abs(f+.145)/.009))
    ivory=mix(ivory,'FFFAFE',.53*np.exp(-np.abs(f-.102)/.019))
    return image_data('Nacre-'+kind.split(' ')[0]+'.png',ivory)
def horn_material(kind,full):
    from atelier import shader
    m=shader('Pearl',full,label=' | '+kind)
    nt=m.node_tree;p=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    t=texture(nt,horn_finish(kind),(-316,590))
    nt.links.new(t.outputs[0],p.inputs['Base Color'])
    return m

