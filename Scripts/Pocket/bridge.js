// The original Actor builds its own meshes, clips, springs and skin uniforms.
// Send indexed geometry once, then send only a small matrix block per mesh.
import * as THREE from 'three';
import {Actor} from './engine/actor.js';
import {jelly} from './engine/render.js';
import {CLIPS} from './engine/motion.js';
import biscuit from './characters/biscuit.js';
import puddle from './characters/puddle.js';

const pets = {};

// Keep the same world-space axis as the Swift rig at any heading.
// The signed wheel and the shake fall share the same planted shoulder.
function floorRoll(r, p, m) {
    const {axis,turn,tuck,squash} = p.floor;
    const a=axis+p.heading;
    r.spin.quaternion.setFromAxisAngle(new THREE.Vector3(Math.sin(a),0,-Math.cos(a)),turn);
    r.settle(0.63*tuck);
    m.rot(r.head,0.20*tuck,0,0.09*Math.sin(turn));
    m.rot(r.armL,-0.6*tuck,0,-0.42*tuck);
    m.rot(r.armR,-0.6*tuck,0,0.42*tuck);
    m.rot(r.earL,-0.36*tuck);
    m.rot(r.earR,-0.36*tuck);
    m.squash(r,1-squash);
    if (p.clip==='dizzy') {
        const wobble=m.bump(p.u,0,0.65);
        m.rot(r.head,0,0,0.19*Math.sin(17*p.u)*wobble);
        m.rot(r.armL ?? r.legFL,0,0,0.75*wobble);
        m.rot(r.armR ?? r.legFR,0,0,-0.75*wobble);
        if (tuck>0.25) m.face(r,'shut');
    } else if (tuck>0.29) m.face(r,'happy');
}

// Measure the downward extent of each load-bearing piece in world space.
// The body rises only as far as the weight transfer requires.
function plant(pet, p) {
    const {a, supports}=pet;
    const k=Math.min(1,4*p.floor.tuck);
    let bottom=Infinity;
    for (const mesh of supports) {
        const e=mesh.matrixWorld.elements, {center:c,radii:r}=mesh.userData.support;
        const low=e[13]+c.x*e[1]+c.y*e[5]+c.z*e[9]-Math.hypot(r.x*e[1],r.y*e[5],r.z*e[9]);
        const overlap=Math.max(0,1-Math.abs(low-bottom)/0.08);
        bottom=Math.min(bottom,low)-0.02*overlap*overlap;
    }
    a.turn.position.set(p.floor.drift/32,-bottom*k,p.floor.drift/45);
    a.turn.updateMatrixWorld(true);
}
export function build(id) {
    const def = id === 'puddle' ? puddle : biscuit;
    const a = new Actor({...def,clips:{...def.clips,scroll:floorRoll,dizzy:floorRoll}}, {
        scene:new THREE.Scene(), over:new THREE.Scene(), behind:new THREE.Scene(),
        camera:new THREE.OrthographicCamera()
    });
    const vertices = [], indices = [], meshes = [];
    a.turn.traverse(o => {
        if (!o.isMesh) return;
        const g = o.geometry, v = g.attributes.position, start = vertices.length/4;
        for (let i=0; i<v.count; i++) vertices.push(v.getX(i), v.getY(i), v.getZ(i), meshes.length);
        for (let i=0; i<(g.index?.count ?? v.count); i++) indices.push(start+(g.index?.getX(i) ?? i));
        meshes.push(o);
    });
    const supports=meshes.filter(o=>[a.r.body,a.r.head,a.r.legBL,a.r.legBR,a.r.legFL,a.r.legFR,a.r.legL,a.r.legR,a.r.armL,a.r.armR].includes(o.parent));
    for (const mesh of supports) {
        mesh.geometry.computeBoundingBox();
        const b=mesh.geometry.boundingBox;
        mesh.userData.support={center:b.getCenter(new THREE.Vector3()),radii:b.getSize(new THREE.Vector3()).multiplyScalar(0.5)};
    }
    pets[id] = {a, meshes, supports, blocks:new Float32Array(meshes.length*60)};
    return [new Float32Array(vertices), new Uint32Array(indices)];
}

export function pose(id, action, phase, t, time, heading, live, vx, vy,
                     side, x, y, reach, press, gripX, gripY, lift, happy, axis, turn, tuck, drift, squash, cycle, weight, speed) {
    const pet = pets[id], {a, meshes, blocks} = pet;
    const clip = ({lieDown:'lie',hold:'drag',release:'idle',loading:'load'})[action] || action;
    const dt = time-pet.last;
    let cur = {clip,u:phase,t,floor:{axis,turn,tuck,drift,squash}}, move;
    if (live) {
        if (!(dt>0 && dt<=0.15)) {
            a.live = false;
            pet.cur = pet.prev = null;
            pet.push = [0,0];
            pet.mix = 1;
        }
        if (pet.cur && (pet.cur.clip!==clip || t<pet.t)) {
            pet.prev = pet.cur;
            pet.mix = 0;
        }
        const step = a.live ? dt : 1/60;
        // Ease strain in with actual travel. Trackpad corrections should
        // barely tug at the ears, while a sprint still bends the body.
        const strength = 0.08+0.68*Math.min(1,speed*2.4);
        const push = [vx,vy].map((v,i)=>pet.push[i]+(strength*v-pet.push[i])*(1-Math.exp(-step*22)));
        move = {dt:step,push,kick:push.map((v,i)=>Math.max(-60,Math.min(60,(v-pet.push[i])*0.12/step)))};
        pet.push = push;
        pet.mix = Math.min(1,pet.mix+step/0.13);
        pet.last = time;
        pet.t = t;
        if (clip==='scroll' || pet.prev?.clip==='scroll') pet.mix=1;
        cur.u = clip!=='scroll' && CLIPS[clip][1] ? (t/CLIPS[clip][0])%1 : phase;
        // Drive steps from the shared distance-sensitive stride clock.
        // The idle clock keeps running across little starts and stops.
        if (!a.live) pet.idle = 0.4;
        pet.idle += step;
        if (clip==='idle') {
            cur.u = (pet.idle/CLIPS.idle[0])%1;
            cur.t = pet.idle;
        } else if (clip==='walk' || clip==='run') {
            cur.u = cycle;
        }
        pet.cur = cur;
    }
    a.turn.position.set(0,0,0);
    let from = live ? pet.prev:null, blend = live ? pet.mix:1;
    // Blend both directions with the same physical step weight. Switching
    // back to idle after a nudge must never replay a full-strength step.
    const stroll = name => name==='idle' || name==='walk';
    if (live && stroll(clip) && (!from || stroll(from.clip) || blend===1)) {
        const idle = {clip:'idle',t:pet.idle,u:(pet.idle/CLIPS.idle[0])%1};
        const walk = {clip:'walk',t,u:cycle};
        cur = weight<0.5 ? idle:walk;
        from = weight<0.5 ? walk:idle;
        blend = weight<0.5 ? 1-weight:weight;
    }
    a.pose(cur,heading,from,blend,time,move);
    if (clip==='scroll' || clip==='dizzy') plant(pet,cur);
    if (happy) for (const e of a.r.eyes) {
        e.open.visible=e.shut.visible=false;
        e.happy.visible=true;
    }
    const bird = id==='puddle', left = a.r.armL ?? a.r.legFL, right = a.r.armR ?? a.r.legFR;
    pet.grip = null;
    meshes.forEach((o,i)=>{
        const off=i*60;
        for(let j=o;j;j=j.parent) if(!j.visible) { blocks[off+47]=0; return; }
        o.onBeforeRender(null,null,null,o.geometry,o.material);
        const u=o.material.uniforms, skin=u.uSkin.value;
        (skin ? u.uLocal.value : o.matrixWorld).toArray(blocks,off);
        u.uParent.value.toArray(blocks,off+16);
        u.uTurn.value.toArray(blocks,off+32);
        u.uP0.value.toArray(blocks,off+36); blocks[off+39]=u.uReach.value.x;
        u.uP1.value.toArray(blocks,off+40); blocks[off+43]=u.uReach.value.y;
        u.color.value.toArray(blocks,off+44); blocks[off+47]=skin ? 2:1;
        jelly.lean.value.toArray(blocks,off+48);
        blocks[off+50]=jelly.tall.value; blocks[off+51]=jelly.wob.value;
        blocks[off+52]=blocks[off+53]=blocks[off+54]=blocks[off+55]=0;
        const j=a.owners.get(o)?.j;
        if (j!==left && j!==right) return;
        const tap = (j===left)===(side>0), f=tap ? reach:lift;
        if (!f) return;
        // Warp from the joint to the pad, leaving the base fused to the coat.
        const tip = bird ? new THREE.Vector3(0,-0.09,0) : new THREE.Vector3(0,-0.27,0);
        const p=a.warp(a.drawn(o,tip));
        const scale=160/(4.1*4/3);
        const sx=p.x*scale, sy=((1.12-p.y)*Math.cos(0.36)+p.z*Math.sin(0.36))*scale;
        if (!tap) pet.grip=[sx+(gripX-sx)*f,sy+(gripY-sy)*f];
        blocks.set([((tap?x:gripX)-sx)*f,((tap?y:gripY)-sy)*f,
                    bird?0.17:0.19, tap?press:0, sx,sy,f,0],off+52);
    });
    return blocks;
}

export function grip(id) { return pets[id].grip; }
