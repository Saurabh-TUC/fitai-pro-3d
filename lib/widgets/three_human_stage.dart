// The app intentionally targets Flutter's stable Material library across SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/fit_models.dart';

class ThreeHumanStage extends StatefulWidget {
  final Exercise exercise;
  final String gender;
  final int skinToneIndex;
  final double height;

  const ThreeHumanStage({
    super.key,
    required this.exercise,
    required this.gender,
    required this.skinToneIndex,
    this.height = 300,
  });

  @override
  State<ThreeHumanStage> createState() => _ThreeHumanStageState();
}

class _ThreeHumanStageState extends State<ThreeHumanStage> {
  late final WebViewController _ctrl;
  bool _anatomyMode = false;
  bool _paused = false;
  double _speed = 1.0;
  String _cam = 'threeq';
  String _phase = 'Concentric';

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0A1020))
      ..addJavaScriptChannel(
        'FitBridge',
        onMessageReceived: (msg) {
          if (mounted && msg.message != _phase) {
            setState(() => _phase = msg.message);
          }
        },
      )
      ..loadHtmlString(_buildHtml());
  }

  @override
  void didUpdateWidget(covariant ThreeHumanStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id ||
        oldWidget.gender != widget.gender ||
        oldWidget.skinToneIndex != widget.skinToneIndex) {
      _pushStateToJs();
    }
  }

  void _pushStateToJs() {
    final ex = widget.exercise;
    _ctrl.runJavaScript(
      "window.setFitState && window.setFitState({"
      "anim:'${ex.anim}',equip:'${ex.equip}',pri:'${ex.primaryCode}',sec:'${ex.secondaryCode}',"
      "gender:'${widget.gender}',skin:${widget.skinToneIndex},anatomy:$_anatomyMode,"
      "speed:$_speed,paused:$_paused,cam:'$_cam'});",
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPeak = _phase == 'Peak Contraction';
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPeak
                        ? const Color(0xFFFF2E63).withValues(alpha: 0.25)
                        : const Color(0xFF38BDF8).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isPeak
                          ? const Color(0xFFFF2E63)
                          : const Color(0xFF38BDF8).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _phase.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: isPeak
                          ? const Color(0xFFFF9EB0)
                          : const Color(0xFF38BDF8),
                    ),
                  ),
                ),
                const Spacer(),
                _miniBtn(
                  _anatomyMode ? 'Anatomy' : 'Realistic',
                  active: _anatomyMode,
                  onTap: () {
                    setState(() => _anatomyMode = !_anatomyMode);
                    _pushStateToJs();
                  },
                ),
                const SizedBox(width: 4),
                _miniBtn(
                  '${_speed}x',
                  onTap: () {
                    setState(() {
                      _speed = _speed == 1.0 ? 0.5 : (_speed == 0.5 ? 1.5 : 1.0);
                    });
                    _pushStateToJs();
                  },
                ),
                const SizedBox(width: 4),
                _miniBtn(
                  _paused ? '▶' : '⏸',
                  onTap: () {
                    setState(() => _paused = !_paused);
                    _pushStateToJs();
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: widget.height,
            child: Stack(
              children: [
                WebViewWidget(controller: _ctrl),
                Positioned(
                  top: 8,
                  right: 10,
                  child: Text(
                    'DRAG 360°',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final c in const [
                            ('front', 'Front'),
                            ('threeq', '3/4'),
                            ('side', 'Side'),
                            ('back', 'Back'),
                            ('spin', 'Spin'),
                          ])
                            GestureDetector(
                              onTap: () {
                                setState(() => _cam = c.$1);
                                _pushStateToJs();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _cam == c.$1
                                      ? const Color(0xFF2563EB)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  c.$2,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: _cam == c.$1
                                        ? Colors.white
                                        : const Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _legendPill('● Target: ${widget.exercise.muscles}',
                    const Color(0xFFFF2E63)),
                _legendPill(
                    widget.exercise.equipLabel, const Color(0xFF38BDF8)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniBtn(String label,
      {bool active = false, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF2563EB)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }

  Widget _legendPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style:
            TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  String _buildHtml() {
    final ex = widget.exercise;
    return '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
  html,body{margin:0;padding:0;width:100%;height:100%;overflow:hidden;
    background:radial-gradient(ellipse at 50% 78%,rgba(56,189,248,.16),transparent 48%),
    linear-gradient(180deg,#101827 0%,#080d18 100%);touch-action:none;}
  canvas{display:block;width:100%!important;height:100%!important;}
</style>
<script src="https://unpkg.com/three@0.160.0/build/three.min.js"></script>
</head>
<body>
<script>
const SKINS=[0xe0ac8a,0xc6865c,0x8d5534,0x5c3621];
let ST={anim:'${ex.anim}',equip:'${ex.equip}',pri:'${ex.primaryCode}',sec:'${ex.secondaryCode}',
  gender:'${widget.gender}',skin:${widget.skinToneIndex},anatomy:false,speed:1,paused:false,cam:'threeq'};

const renderer=new THREE.WebGLRenderer({antialias:true,alpha:true,powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(window.devicePixelRatio||1,2));
renderer.setSize(window.innerWidth,window.innerHeight);
renderer.outputColorSpace=THREE.SRGBColorSpace;
renderer.toneMapping=THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure=1.15;
renderer.shadowMap.enabled=true;
renderer.shadowMap.type=THREE.PCFSoftShadowMap;
document.body.appendChild(renderer.domElement);

const scene=new THREE.Scene();
const camera=new THREE.PerspectiveCamera(36,window.innerWidth/window.innerHeight,0.1,30);

scene.add(new THREE.HemisphereLight(0xf1f5f9,0x272025,1.25));
const key=new THREE.DirectionalLight(0xffe5cf,2.1);
key.position.set(2.5,4.2,2.8); key.castShadow=true; key.shadow.mapSize.set(1024,1024);
scene.add(key);
const rim=new THREE.DirectionalLight(0x38bdf8,1.35); rim.position.set(-2.6,2.8,-2.6); scene.add(rim);
const fill=new THREE.DirectionalLight(0xffcdb8,0.65); fill.position.set(-2.4,1.6,3.0); scene.add(fill);

function makeFiberTex(){
  const c=document.createElement('canvas'); c.width=128; c.height=128;
  const ctx=c.getContext('2d');
  ctx.fillStyle='#808080'; ctx.fillRect(0,0,128,128);
  for(let i=0;i<128;i+=3){
    ctx.fillStyle=i%6===0?'rgba(255,255,255,0.22)':'rgba(0,0,0,0.18)';
    ctx.fillRect(i,0,1.5,128);
  }
  const t=new THREE.CanvasTexture(c); t.wrapS=t.wrapT=THREE.RepeatWrapping; return t;
}
const fiberTex=makeFiberTex();

const floor=new THREE.Mesh(new THREE.CircleGeometry(2.5,64),
  new THREE.MeshStandardMaterial({color:0x0f172a,roughness:0.32,metalness:0.28,transparent:true,opacity:0.86}));
floor.rotation.x=-Math.PI/2; floor.receiveShadow=true; scene.add(floor);
const ring=new THREE.Mesh(new THREE.RingGeometry(0.92,0.96,64),
  new THREE.MeshBasicMaterial({color:0x38bdf8,transparent:true,opacity:0.42,side:THREE.DoubleSide}));
ring.rotation.x=-Math.PI/2; ring.position.y=0.003; scene.add(ring);

const mats={};
function getMat(k){
  if(!mats[k]) mats[k]=new THREE.MeshPhysicalMaterial({
    color:SKINS[ST.skin],roughness:0.46,metalness:0.0,clearcoat:0.14,clearcoatRoughness:0.4,
    bumpMap:fiberTex,bumpScale:0.004,emissive:0x000000,emissiveIntensity:0
  });
  return mats[k];
}
const shortsMat=new THREE.MeshPhysicalMaterial({color:0x132038,roughness:0.36,metalness:0.12,clearcoat:0.35});
const accentMat=new THREE.MeshStandardMaterial({color:0x38bdf8,roughness:0.3,metalness:0.3});
const shoeMat=new THREE.MeshStandardMaterial({color:0x1e293b,roughness:0.42,metalness:0.1});
const soleMat=new THREE.MeshStandardMaterial({color:0xf8fafc,roughness:0.5});
const hairMat=new THREE.MeshStandardMaterial({color:0x1b1615,roughness:0.65});

function addM(p,geo,mat,x,y,z,sx=1,sy=1,sz=1){
  const m=new THREE.Mesh(geo,mat);
  m.position.set(x,y,z); m.scale.set(sx,sy,sz); m.castShadow=true; m.receiveShadow=true; p.add(m); return m;
}
function sph(p,mat,x,y,z,sx,sy,sz){ return addM(p,new THREE.SphereGeometry(1,28,20),mat,x,y,z,sx,sy,sz); }

const root=new THREE.Group(); scene.add(root);
const hips=new THREE.Group(); hips.position.set(0,0.96,0); root.add(hips);
const mBase=getMat('base'),mC=getMat('c'),mA=getMat('a'),mG=getMat('g'),
  mS=getMat('s'),mU=getMat('u'),mF=getMat('f'),mT=getMat('t'),mL=getMat('l');

sph(hips,mG,0,0.01,0,0.195,0.14,0.125);
sph(hips,mG,-0.1,-0.01,-0.045,0.105,0.115,0.118);
sph(hips,mG,0.1,-0.01,-0.045,0.105,0.115,0.118);
addM(hips,new THREE.CylinderGeometry(0.188,0.20,0.23,36),shortsMat,0,-0.02,0,1,1,0.72);
[-1,1].forEach(s=>addM(hips,new THREE.BoxGeometry(0.01,0.17,0.01),accentMat,s*0.182,-0.02,0.05));

const spine=new THREE.Group(); spine.position.set(0,0.105,0); hips.add(spine);
sph(spine,mA,0,0.11,0,0.138,0.20,0.105);
for(let r=0;r<3;r++) [-1,1].forEach(s=>sph(spine,mA,s*(0.042+r*0.002),0.17-r*0.062,0.088,0.042,0.026,0.018));

const chest=new THREE.Group(); chest.position.set(0,0.22,0); spine.add(chest);
sph(chest,mC,0,0.13,0,0.20,0.20,0.12);
[-1,1].forEach(s=>{
  const pec=sph(chest,mC,s*0.09,0.155,0.086,0.102,0.072,0.046); pec.rotation.z=s*-0.12;
  sph(chest,mC,s*0.155,0.05,-0.032,0.062,0.14,0.074);
});
const topBand=addM(chest,new THREE.CylinderGeometry(0.185,0.165,0.16,32),shortsMat,0,0.13,0,1.02,1,0.72);
topBand.visible=false;

const neck=new THREE.Group(); neck.position.set(0,0.30,0); chest.add(neck);
addM(neck,new THREE.CylinderGeometry(0.052,0.064,0.11,24),mBase,0,0.045,0);
const head=new THREE.Group(); head.position.set(0,0.19,0.01); neck.add(head);
sph(head,mBase,0,0,0,0.096,0.122,0.095);
sph(head,mBase,0,-0.052,0.048,0.064,0.044,0.062);
sph(head,hairMat,0,0.03,-0.01,0.099,0.098,0.098);

function makeArm(s){
  const sh=new THREE.Group(); sh.position.set(s*0.225,0.235,0); chest.add(sh);
  sph(sh,mS,0,-0.005,0,0.08,0.086,0.082);
  sph(sh,mU,0,-0.13,0.01,0.055,0.125,0.058);
  const el=new THREE.Group(); el.position.set(0,-0.275,0.01); sh.add(el);
  sph(el,mBase,0,0,0,0.042,0.042,0.042);
  sph(el,mF,0,-0.11,0.008,0.043,0.12,0.045);
  const hand=new THREE.Group(); hand.position.set(0,-0.245,0.01); el.add(hand);
  sph(hand,mBase,0,-0.025,0.01,0.034,0.05,0.024);
  return {sh,el,hand};
}
const armL=makeArm(-1), armR=makeArm(1);

function makeLeg(s){
  const hip=new THREE.Group(); hip.position.set(s*0.106,-0.105,0); hips.add(hip);
  sph(hip,mT,0,-0.11,0.01,0.084,0.17,0.085);
  sph(hip,mT,s*0.02,-0.22,-0.03,0.064,0.15,0.062);
  const knee=new THREE.Group(); knee.position.set(0,-0.405,0.005); hip.add(knee);
  sph(knee,mBase,0,0,0,0.052,0.058,0.054);
  sph(knee,mL,0,-0.14,-0.015,0.058,0.145,0.062);
  const foot=new THREE.Group(); foot.position.set(0,-0.405,0.005); knee.add(foot);
  sph(foot,shoeMat,0,-0.01,0.055,0.054,0.042,0.118);
  addM(foot,new THREE.BoxGeometry(0.105,0.024,0.24),soleMat,0,-0.042,0.058);
  return {hip,knee,foot};
}
const legL=makeLeg(-1), legR=makeLeg(1);

const steel=new THREE.MeshStandardMaterial({color:0xcbd5e1,roughness:0.22,metalness:0.85});
const plateM=new THREE.MeshStandardMaterial({color:0x1e293b,roughness:0.38,metalness:0.45});
const barbell=new THREE.Group();
addM(barbell,new THREE.CylinderGeometry(0.015,0.015,1.42,12),steel,0,0,0).rotation.z=Math.PI/2;
[-0.58,0.58].forEach(px=>{
  addM(barbell,new THREE.CylinderGeometry(0.14,0.14,0.048,24),plateM,px,0,0).rotation.z=Math.PI/2;
  addM(barbell,new THREE.TorusGeometry(0.14,0.009,10,28),accentMat,px,0,0).rotation.y=Math.PI/2;
});
scene.add(barbell);

function makeDB(){
  const g=new THREE.Group();
  addM(g,new THREE.CylinderGeometry(0.014,0.014,0.18,10),steel,0,0,0).rotation.z=Math.PI/2;
  [-0.075,0.075].forEach(px=>addM(g,new THREE.CylinderGeometry(0.048,0.048,0.04,14),plateM,px,0,0).rotation.z=Math.PI/2);
  scene.add(g); return g;
}
const dbL=makeDB(), dbR=makeDB();
const bench=new THREE.Group();
addM(bench,new THREE.BoxGeometry(0.32,0.07,1.08),plateM,0,0.42,0.02);
addM(bench,new THREE.BoxGeometry(0.07,0.42,0.07),steel,0,0.21,-0.36);
addM(bench,new THREE.BoxGeometry(0.07,0.42,0.07),steel,0,0.21,0.38);
scene.add(bench);
const pullbar=new THREE.Group();
addM(pullbar,new THREE.CylinderGeometry(0.022,0.022,1.25,14),steel,0,2.04,0).rotation.z=Math.PI/2;
[-0.6,0.6].forEach(px=>addM(pullbar,new THREE.CylinderGeometry(0.022,0.022,2.04,10),steel,px,1.02,0));
scene.add(pullbar);

let orbitY=0.52, orbitX=0.18, targetY=0.52, targetX=0.18, dist=3.45, drag=false, lx=0, ly=0;
renderer.domElement.addEventListener('pointerdown',e=>{drag=true;lx=e.clientX;ly=e.clientY;});
window.addEventListener('pointermove',e=>{
  if(!drag)return;
  targetY-=(e.clientX-lx)*0.012;
  targetX=Math.max(-0.2,Math.min(0.85,targetX+(e.clientY-ly)*0.008));
  lx=e.clientX; ly=e.clientY;
});
window.addEventListener('pointerup',()=>drag=false);

function applyBuild(){
  const isF=ST.gender==='f';
  chest.scale.set(isF?0.86:1.03,1,isF?0.92:1.02);
  hips.scale.set(isF?1.06:0.98,1,isF?1.04:1.0);
  topBand.visible=isF && !ST.anatomy;
}

window.setFitState=function(next){
  Object.assign(ST,next);
  applyBuild();
  if(next.cam==='front'){targetY=0.05;targetX=0.14;}
  if(next.cam==='threeq'){targetY=0.52;targetX=0.18;}
  if(next.cam==='side'){targetY=Math.PI/2;targetX=0.14;}
  if(next.cam==='back'){targetY=Math.PI;targetX=0.18;}
};
applyBuild();

let simT=0, lastTs=0, lastPhase='';
function animate(ts){
  requestAnimationFrame(animate);
  if(!lastTs) lastTs=ts;
  const dt=Math.min(0.05,(ts-lastTs)/1000); lastTs=ts;
  if(!ST.paused) simT+=dt*ST.speed;
  if(ST.cam==='spin' && !drag) targetY+=dt*0.75;

  const u=simT/1.38, idx=Math.floor(u), cyc=u%1;
  const raw=Math.min(1,Math.max(0,(cyc-0.08)/0.84));
  const ease=raw<0.5?4*raw*raw*raw:1-Math.pow(-2*raw+2,3)/2;
  const p=(idx%2===0)?ease:(1-ease);
  const strain=Math.sin(Math.PI*ease);

  root.position.set(0,0,0); root.rotation.set(0,0,0);
  hips.position.set(0,0.96,0); hips.rotation.set(0,0,0);
  spine.rotation.set(0,0,0); chest.rotation.set(0,0,0);
  [armL,armR].forEach(a=>{a.sh.rotation.set(0,0,0);a.el.rotation.set(0,0,0);});
  [legL,legR].forEach(l=>{l.hip.rotation.set(0,0,0);l.knee.rotation.set(0,0,0);l.foot.rotation.set(0,0,0);});

  const a=ST.anim;
  bench.visible=a==='bench'; pullbar.visible=a==='pull';
  barbell.visible=ST.equip==='b'; dbL.visible=dbR.visible=ST.equip==='d';

  if(a==='squat'){
    hips.position.y=0.96-p*0.36; hips.rotation.x=p*0.24; spine.rotation.x=p*0.2;
    legL.hip.rotation.x=legR.hip.rotation.x=-p*1.35;
    legL.knee.rotation.x=legR.knee.rotation.x=p*1.55;
    legL.foot.rotation.x=legR.foot.rotation.x=-p*0.42;
    if(ST.equip==='b'){armL.sh.rotation.set(-0.9,0,-0.55);armL.el.rotation.x=-1.35;armR.sh.rotation.set(-0.9,0,0.55);armR.el.rotation.x=-1.35;}
    else{armL.sh.rotation.set(-1.1*p,0,-0.15);armL.el.rotation.x=-0.8*p;armR.sh.rotation.set(-1.1*p,0,0.15);armR.el.rotation.x=-0.8*p;}
  }else if(a==='press'){
    armL.sh.rotation.set(-1.85-p*1.1,0,-0.32+p*0.14); armR.sh.rotation.set(-1.85-p*1.1,0,0.32-p*0.14);
    armL.el.rotation.x=armR.el.rotation.x=-1.45+p*1.35;
  }else if(a==='curl'){
    armL.sh.rotation.set(-0.1,0,-0.12); armR.sh.rotation.set(-0.1,0,0.12);
    armL.el.rotation.x=armR.el.rotation.x=-0.2-p*2.05;
  }else if(a==='hinge'){
    hips.rotation.x=0.08+p*1.02; hips.position.y=0.96-p*0.08;
    legL.hip.rotation.x=legR.hip.rotation.x=-p*0.72; legL.knee.rotation.x=legR.knee.rotation.x=p*0.32;
    armL.sh.rotation.x=armR.sh.rotation.x=-p*1.02;
  }else if(a==='row'){
    hips.rotation.x=0.84; spine.rotation.x=0.14;
    legL.hip.rotation.x=legR.hip.rotation.x=-0.65; legL.knee.rotation.x=legR.knee.rotation.x=0.45;
    armL.sh.rotation.set(-0.9+p*0.95,0,-0.2); armL.el.rotation.x=-0.2-p*1.45;
    armR.sh.rotation.set(-0.9+p*0.95,0,0.2); armR.el.rotation.x=-0.2-p*1.45;
  }else if(a==='bench'){
    root.position.set(0,0.52,0); root.rotation.x=-Math.PI/2; hips.position.y=0.12;
    legL.hip.rotation.x=legR.hip.rotation.x=-0.9; legL.knee.rotation.x=legR.knee.rotation.x=1.6;
    armL.sh.rotation.set(-1.55,0,-0.5+p*0.25); armL.el.rotation.x=-1.3+p*1.2;
    armR.sh.rotation.set(-1.55,0,0.5-p*0.25); armR.el.rotation.x=-1.3+p*1.2;
  }else if(a==='pull'){
    hips.position.y=1.15+p*0.34;
    armL.sh.rotation.set(-3.05,0,-0.32); armR.sh.rotation.set(-3.05,0,0.32);
    armL.el.rotation.x=armR.el.rotation.x=-0.2-p*1.45;
    legL.knee.rotation.x=legR.knee.rotation.x=0.35;
  }else if(a==='lunge'){
    hips.position.y=0.96-p*0.28;
    legL.hip.rotation.x=-p*1.1; legL.knee.rotation.x=p*1.25;
    legR.hip.rotation.x=p*0.55; legR.knee.rotation.x=p*1.35;
  }else if(a==='push'){
    root.rotation.x=Math.PI/2-0.14-p*0.14; root.position.set(0,0.36-p*0.16,0.32);
    armL.sh.rotation.set(-1.45,0,-0.3); armR.sh.rotation.set(-1.45,0,0.3);
    armL.el.rotation.x=armR.el.rotation.x=-0.15-p*1.35;
  }else if(a==='plank'){
    root.rotation.x=Math.PI/2-0.08; root.position.set(0,0.28+Math.sin(simT*2)*0.012,0.32);
    armL.sh.rotation.set(-1.45,0,-0.15); armR.sh.rotation.set(-1.45,0,0.15);
    armL.el.rotation.x=armR.el.rotation.x=-1.55;
  }else if(a==='climb'){
    root.rotation.x=Math.PI/2-0.16; root.position.set(0,0.35,0.32);
    armL.sh.rotation.set(-1.45,0,-0.15); armR.sh.rotation.set(-1.45,0,0.15);
    legL.hip.rotation.x=-0.1-p*1.25; legL.knee.rotation.x=0.2+p*1.4;
    legR.hip.rotation.x=-1.35+p*1.25; legR.knee.rotation.x=1.6-p*1.4;
  }else if(a==='crunch'){
    root.rotation.x=-Math.PI/2; root.position.set(0,0.12,-0.18);
    legL.hip.rotation.x=legR.hip.rotation.x=-1.15; legL.knee.rotation.x=legR.knee.rotation.x=1.85;
    spine.rotation.x=0.15+p*0.72; chest.rotation.x=p*0.35;
    armL.sh.rotation.set(-1.9,0,-0.3); armR.sh.rotation.set(-1.9,0,0.3);
    armL.el.rotation.x=armR.el.rotation.x=-1.8;
  }else if(a==='jack'){
    hips.position.y=0.96+Math.sin(Math.PI*p)*0.08;
    armL.sh.rotation.z=-0.18-p*2.65; armR.sh.rotation.z=0.18+p*2.65;
    legL.hip.rotation.z=-p*0.36; legR.hip.rotation.z=p*0.36;
  }else if(a==='burpee'){
    hips.position.y=0.96-p*0.58; root.rotation.x=p*0.9;
    legL.hip.rotation.x=legR.hip.rotation.x=-p*1.2; legL.knee.rotation.x=legR.knee.rotation.x=p*1.3;
    armL.sh.rotation.x=armR.sh.rotation.x=-p*2.2;
  }

  root.updateMatrixWorld(true);
  const hL=new THREE.Vector3(), hR=new THREE.Vector3();
  armL.hand.getWorldPosition(hL); armR.hand.getWorldPosition(hR);
  if(barbell.visible) barbell.position.copy(hL).lerp(hR,0.5);
  if(dbL.visible){dbL.position.copy(hL); dbR.position.copy(hR);}

  const baseHex=ST.anatomy?0xdbe3ee:SKINS[ST.skin];
  mBase.color.setHex(baseHex);
  ['c','a','g','s','u','f','t','l'].forEach(k=>{
    const m=mats[k];
    m.bumpScale=ST.anatomy?0.018:0.004;
    if(ST.pri.includes(k)){
      m.color.setHex(0xff527a); m.emissive.setHex(0xff2e63); m.emissiveIntensity=0.4+0.9*strain;
    }else if(ST.sec.includes(k)){
      m.color.setHex(0xfbbf24); m.emissive.setHex(0xf59e0b); m.emissiveIntensity=0.22+0.5*strain;
    }else{
      m.color.setHex(baseHex); m.emissive.setHex(0x000000); m.emissiveIntensity=0;
    }
  });

  orbitY+=(targetY-orbitY)*0.12; orbitX+=(targetX-orbitX)*0.12;
  const lookY=['bench','push','plank','climb','crunch'].includes(a)?0.45:0.98;
  camera.position.set(Math.sin(orbitY)*Math.cos(orbitX)*dist, lookY+Math.sin(orbitX)*dist, Math.cos(orbitY)*Math.cos(orbitX)*dist);
  camera.lookAt(0,lookY,0);
  renderer.render(scene,camera);

  const ph=strain>0.78?'Peak Contraction':(idx%2===0?'Concentric':'Eccentric');
  if(ph!==lastPhase){ lastPhase=ph; if(window.FitBridge) FitBridge.postMessage(ph); }
}
requestAnimationFrame(animate);
window.addEventListener('resize',()=>{
  camera.aspect=window.innerWidth/window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth,window.innerHeight);
});
</script>
</body>
</html>
''';
  }
}
