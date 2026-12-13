/* COMUNIDADE · pagina do app (04/12). Aprovada no mockup /mockups/comunidade-padrao/ (topo B: capsula que some).
   Partes: APP (mensagens) · DADOS · PARA VOCE · GRUPOS · DESAFIOS · CONVERSA · NOVO STORY · VER STORIES · NAVEGACAO · TOQUES */

/* ---------- APP: a pagina abre num iframe (modo app = ?app) e fala com o app por postMessage ---------- */
const NO_APP = /\bapp\b/.test(location.search)
const fala = (o) => { if (window.parent !== window) try { window.parent.postMessage(o, '*') } catch (e) { /* fora do app */ } }
const dock = (mostra) => fala({ bynd: 'dock', mostra })
const ir = (tela, params) => { fala({ bynd: 'ir', tela, params }); if (!NO_APP) toast('Abriria: ' + tela + (params?.id ? ' · ' + params.id : '')) }
if (NO_APP) {
  try { const pd = parent.document, alvo = pd.querySelector('.screen') || pd.body, pr = pd.createElement('div'); pr.style.cssText = 'position:absolute;visibility:hidden;padding-top:var(--safe-top)'; alvo.appendChild(pr); const v = parseFloat(parent.getComputedStyle(pr).paddingTop); pr.remove(); if (v > 0) document.documentElement.style.setProperty('--sa', (v + 11) + 'px') } catch (e) { /* app em outro dominio */ }
}
const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)]
function toast(t) { $$('.toast').forEach((x) => x.remove()); const d = document.createElement('div'); d.className = 'toast'; d.textContent = t; document.body.append(d); setTimeout(() => d.remove(), 2000) }
const I = (n, s = 18, st = '') => `<svg class="i" style="width:${s}px;height:${s}px;${st}"><use href="#${n}"/></svg>`
const o = '<sup class="o">o</sup>'

/* ---------- DADOS ---------- */
const UN = (id, w = 120, h) => `https://images.unsplash.com/photo-${id}?w=${w}${h ? `&h=${h}` : ''}&q=70&auto=format&fit=crop${h ? '' : '&crop=faces'}`
const P = {
  eu: ['Você', '/img/pessoa-eu.webp'],
  ca: ['Carla', UN('1508214751196-bcfd4ca60f91'), 'mãe'], ro: ['Roberto', UN('1614289371518-722f2615943d'), 'pai'], ju: ['Júlia', UN('1494790108377-be9c29b29330'), 'irmã'], vo: ['Vó Lúcia', UN('1566616213894-2d4e1baee5d8'), 'avó'],
  pe: ['Pedro', UN('1539571696357-5a69c17a67c6')], ra: ['Rafa', UN('1566492031773-4f4e44671857')], ma: ['Malu', UN('1517841905240-472988babdf9')],
  di: ['Diego', UN('1547425260-76bcadfb4f2c')], fe: ['Fernanda', UN('1573496359142-b8d87734a5a2')], lu: ['Lucas', UN('1570295999919-56ceb5ecca61')], pa: ['Paula', UN('1580489944761-15a19d654956')],
  ga: ['Gabi', UN('1489424731084-a5d8b219a5bb')], th: ['Thiago', UN('1595152772835-219674b2a8a6')], la: ['Lari', UN('1548142813-c348350df52b')] }
const av = (id, s = 36) => `<span class="av" style="width:${s}px;height:${s}px;background-image:url(${P[id][1]})"></span>`
const nm = (id) => P[id][0]
const COR = { ca: '#f4b8a0', ro: '#9cc4ff', ju: '#f1d98c', vo: '#8fd6ab', pe: '#9cc4ff', ra: '#f4b8a0', ma: '#8fd6ab', di: '#f1d98c', fe: '#8fd6ab', lu: '#9cc4ff', pa: '#f4b8a0', ga: '#f1d98c', th: '#9cc4ff', la: '#8fd6ab' }
const FOTO_G = { fam: '1542037104857-ffbb0b9155fb', fac: '1511632765486-a01980e01a18', trab: '1522071820081-009f0129c71c', pri: '1529156069898-49953e39b3ac' }
const gf = (g, w = 120) => UN(FOTO_G[g], w, w)
const GR = {
  fam: { n: 'Família', m: ['ju', 'ca', 'ro', 'vo'], disp: 'sono', med: 'média de sono', tit: 'Júlia está 12 min na sua frente', ganha: 'ganha a maior média de sono',
    rk: [['ju', '7h54'], ['eu', '7h42'], ['vo', '7h31'], ['ca', '7h12'], ['ro', '6h48']] },
  fac: { n: 'Amigos da faculdade', m: ['pe', 'ra', 'ma'], disp: 'treinos', med: 'treinos na semana', tit: 'Você lidera, Pedro está colado', ganha: 'ganha quem treinar mais dias',
    rk: [['eu', '5 dias'], ['pe', '4 dias'], ['ra', '4 dias'], ['ma', '2 dias']] },
  trab: { n: 'Turma do trabalho', m: ['di', 'fe', 'lu', 'pa'], disp: 'passos', med: 'média de passos', tit: 'Fernanda lidera com folga', ganha: 'ganha a maior média de passos',
    rk: [['fe', '12.140'], ['lu', '9.870'], ['di', '9.020'], ['eu', '8.410'], ['pa', '6.300']] },
  pri: { n: 'Primos', m: ['ga', 'th', 'la'], disp: 'sono', med: 'média de sono', tit: 'Gabi está 6 min na sua frente', ganha: 'ganha a maior média de sono',
    rk: [['ga', '7h48'], ['eu', '7h42'], ['la', '7h05'], ['th', '6h02']] } }
for (const g in GR) { const G = GR[g], i = G.rk.findIndex(([id]) => id === 'eu'); G.pos = [i + 1, G.rk.length]; G.quem = G.m.map(nm).join(', ') + ', você' }
/* 04/12 (Luiz, auditoria): os SEUS desafios vêm do caderno único do app (o mesmo da página do Desafio, de Objetivos, do Diário e da Home):
   parent.__byndDesafios (store da Comunidade, guardado em localStorage 'bynd-comunidade-v6'). Nada de número escrito aqui.
   Fora do app (página aberta sozinha), lê o mesmo localStorage e calcula só o dia. */
const CHAVE_DZ = 'bynd-comunidade-v6'
const API = () => { try { const a = window.parent !== window && parent.__byndDesafios; return a && a.comunidade ? a : null } catch (e) { return null } }
const DZ_INFO = { alcool30: { ic: 'taca', n: 'Sem álcool', img: 'home-noite-lua-mar', nome: '30 dias sem álcool', dias: 30, manual: true, q: 'Hoje foi sem álcool?', x: 'Marque o dia até as 10h de amanhã.' },
  caminhar14: { ic: 'anda', n: 'Caminhar', img: 'atv-azul8', pos: 'center 70%', nome: 'Caminhar depois do almoço', dias: 14, x: '10 minutos a pé depois de comer. A pulseira confere.' },
  sono21: { ic: 'lua', n: 'Sono', img: 'home-noite-estrelas', nome: '21 noites de sono', dias: 21, noite: true, x: 'Deitar até 23h15. A pulseira confere sozinha.' } }
const isoHoje = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}` }
const diasEntre = (a, b) => Math.round((new Date(b + 'T12:00') - new Date(a + 'T12:00')) / 864e5)
function meusDz() {
  const a = API(); if (a) try { return a.comunidade() } catch (e) { /* segue para o localStorage */ }
  try { const v = JSON.parse(localStorage.getItem(CHAVE_DZ)) || {}, hj = isoHoje(), dia0 = (n) => { const d = new Date(); d.setDate(d.getDate() - n); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}` }
    // página aberta sozinha e sem o caderno: o mesmo cenário do app (Sem álcool dia 18 · Caminhar dia 10 · Sono noite 9)
    if (!v.meus) v.meus = { alcool30: { inicio: dia0(17) }, caminhar14: { inicio: dia0(9) }, sono21: { inicio: dia0(8) } }
    return Object.entries(v.meus || {}).filter(([id]) => DZ_INFO[id]).map(([id, m]) => { const I0 = DZ_INFO[id], k = diasEntre(m.inicio, hj) + 1, mk = (v.marcas || {})[id] || {}
      return { id, nome: I0.nome, dias: I0.dias, noite: !!I0.noite, manual: !!I0.manual, comecou: k >= 1, hojeK: Math.max(0, Math.min(k, I0.dias)), hoje: mk[hj] === true ? 'sim' : mk[hj] === false ? 'nao' : null, pos: 0, de: 0, amigos: [], origem: '' } }).filter((x) => x.hojeK <= x.dias)
  } catch (e) { return [] } }
const ORDEM_DZ = ['alcool30', 'caminhar14', 'sono21']
const meusComecados = () => meusDz().filter((x) => x.comecou).sort((a, b) => (ORDEM_DZ.indexOf(a.id) + 99) % 99 - (ORDEM_DZ.indexOf(b.id) + 99) % 99)
const seloDz = (x) => x.hoje === 'sim' ? (x.manual ? 'Marcado hoje' : 'Feito hoje') : x.hoje === 'nao' ? 'Não contou' : x.manual ? 'Marcar até 10h' : x.noite ? 'Esta noite' : 'Falta hoje'
// o número grande = dias (ou noites) cumpridos, o MESMO do topo da página do Desafio, da Home e de Objetivos; embaixo, em que dia está e a posição
const subDz = (x) => [`${x.noite ? 'Noite' : 'Dia'} ${x.hojeK}`, x.pos && x.de > 1 ? `${x.pos}${o} de ${x.de}` : ''].filter(Boolean).join(' · ')
const cartaoDz = (x) => { const I0 = DZ_INFO[x.id] || {}
  return `<button class="dc" data-desafio="${x.id}"><span class="dc-k">${I(I0.ic || 'bandeira', 17)}<span>${I0.n || x.curto || x.nome}</span><svg class="i dc-seta"><use href="#chev"/></svg></span>
   <span class="dc-v num">${x.pts ?? x.hojeK}<small>de ${x.dias}</small></span><em class="dc-e">${seloDz(x)}</em><span class="dc-s">${subDz(x)}</span></button>` }
function pintaSeusDz() { const el = $('#seusDz'); if (!el) return; const xs = meusComecados()
  el.innerHTML = xs.length ? `${sec('bandeira', 'Seus desafios', 'Ver todos', 'de')}<div class="dc-fila">${xs.map(cartaoDz).join('')}</div>` : '' }
const sec = (ic, t, ver, aba) => `<div class="sec-hl"><h2 class="sec-h">${I(ic)}${t}</h2>${ver ? `<a class="ver" ${aba ? `data-aba-ir="${aba}"` : ''}>${ver}${I('chev', 14)}</a>` : ''}</div>`
const linhaRk = (id, v, p, i) => `<div class="rk-l ${id === 'eu' ? 'eu' : ''}"><span class="rk-p">${i + 1}</span>${av(id, 28)}<span class="rk-n">${nm(id)}</span><span class="rk-b"><i style="width:${p}%"></i></span><span class="rk-v num">${v}</span></div>`
const pctRk = (G) => { const n = (v) => /h/.test(v) ? (+v.split('h')[0]) * 60 + +v.split('h')[1] : parseFloat(v.replace('.', '')); const mx = n(G.rk[0][1]); return G.rk.map(([, v]) => Math.round(n(v) / mx * 100)) }
function rkCurto(G) { const p = pctRk(G), eu = G.rk.findIndex(([id]) => id === 'eu'), idx = eu < 3 ? [0, 1, 2, 3] : [0, 1, 2, eu]
  return idx.filter((i) => G.rk[i]).map((i) => linhaRk(G.rk[i][0], G.rk[i][1], p[i], i)).join('') }
const rkTodo = (G) => { const p = pctRk(G); return G.rk.map(([id, v], i) => linhaRk(id, v, p[i], i)).join('') }
const cartaoGrupo = (g) => { const G = GR[g]; return `<div class="cartao gc" data-grupo="${g}"><div class="dp-h"><span class="gfp" style="background-image:url(${gf(g, 84)})"></span><b>${G.n}</b><span>você · ${G.pos[0]}${o} de ${G.pos[1]}</span></div>
  <p class="dp-tit">${G.tit}</p><p class="dp-sub">${G.med} · termina domingo</p>
  <div class="rk">${rkCurto(G)}</div>
  <div class="dp-pe"><span>faltam 3 dias</span><a class="ver" data-placar="${g}">Ver todos${I('chev', 14)}</a></div></div>` }

/* ---------- PARA VOCE (sem "O que rolou" — virou story; com cartao de check-in) ---------- */
const prem = ({ id, img, pos, k, t, x, u, bt, attr = '' }) => `<div class="prem" data-desafio="${id}" style="--im:url(/img/${img}.webp)${pos ? `;--pos:${pos}` : ''}">
   <span class="prem-k">${k}</span><h3 class="prem-t">${t}</h3><p class="prem-x">${x}</p>
   <span class="prem-pe"><span class="prem-u">${u}</span><button class="prem-bt" ${attr}>${bt}</button></span></div>`
$('#pv').innerHTML = `
 <div class="st-fila"></div>
 <section class="sec" id="seusDz"></section>
 <section class="sec">${sec('trofeu', 'Nos seus grupos', 'Ver grupos', 'gr')}
  <div class="gc-fila" id="gcFila">${Object.keys(GR).map(cartaoGrupo).join('')}</div>
  <div class="pts gc-pts">${Object.keys(GR).map((g, k) => `<i class="${k ? '' : 'on'}"></i>`).join('')}</div></section>
 <div class="destaque">${prem({ id: 'passos10', img: 'home-azul-corredor', k: 'Desafio de atleta · Marina Lopes', t: '10 mil passos por dia, 21 dias', x: 'Três semanas para colocar o corpo em movimento. A pulseira conta sozinha.', u: '1.240 pessoas · começa seg', bt: 'Participar', attr: 'data-part="passos10"' })}</div>`
// 04/12 (Luiz, ordem C): stories → seus desafios com prazo de hoje → disputa dos grupos → desafio de atleta (descoberta) por último
pintaSeusDz()

/* ---------- GRUPOS ---------- */
const GL = [{ g: 'fam', h: '07:45', m: 'Vó Lúcia: Parabéns, Júlia. Mas a vó tá de olho.', c: 2 }, { g: 'fac', h: '07:30', m: 'Malu: Café pos-treino. Vou alcançar vocês.', cam: 1, c: 1 },
  { g: 'trab', h: '10:12', m: 'Fernanda: Olha quem acordou cedo' }, { g: 'pri', h: '07:20', m: 'Thiago: Dormi 7h02. Respeitem.', mudo: 1 }]
$('#gr').innerHTML = `
 <div class="lista gl">${GL.map((x) => `<div class="li" data-grupo="${x.g}"><span class="gfl" style="background-image:url(${gf(x.g, 112)})"></span>
  <div class="li-c"><p class="li-t"><span>${GR[x.g].n}</span><em class="${x.c ? 'lj' : ''}">${x.h}</em></p><p class="li-s">${x.cam ? I('cam', 14) : ''}<span>${x.m}</span>${x.mudo ? I('mudo', 14).replace('class="i"', 'class="i mudo"') : ''}${x.c ? `<i class="cont">${x.c}</i>` : ''}</p>
  <p class="gl-q">${GR[x.g].quem} · disputa de ${GR[x.g].disp}</p></div></div>`).join('')}</div>
 <div class="par"><button class="bt" data-toast="Abriria Criar grupo">${I('mais', 16, 'stroke-width:1.8')}Criar grupo</button><button class="bt-v" data-toast="Abriria Entrar com codigo">Entrar com código</button></div>`

/* ---------- DESAFIOS ---------- */
const ABERTOS = [
  { id: 'passos10', img: 'atv-azul3', k: 'Desafio · 21 dias', t: '10 mil passos', x: 'A pulseira conta sozinha, todos os dias as 23h59.', p: '3.420' },
  { id: 'sol14', img: 'home-azul-montanha', k: 'Desafio · 14 dias', t: 'Sol pela manhã', x: '15 minutos de luz natural antes das 10h.', p: '640' },
  { id: 'sono8x21', img: 'home-n-noite-hora-azul', k: 'Desafio · 21 dias', t: '8 horas de sono', x: 'Dormir 8 horas por noite. A pulseira confere.', p: '3.120' },
  { id: 'respira7', img: 'resp-montanha', k: 'Dra. Lívia · 7 dias', t: '5 minutos de respiração', x: 'Uma pausa guiada por dia para baixar o estresse.', p: '2.050' }]
const SOBRE = {
  passos10: { img: 'atv-azul3', dur: '21', ini: 'seg', p: '3.420', o: 'Dar 10 mil passos todos os dias, por três semanas. Vale qualquer passo: caminhada, corrida, escada, ir a pé ao mercado.',
    regra: [['pes', 'A pulseira conta sozinha', 'os passos do dia fecham às 23h59; nada para marcar'], ['cal', 'Um dia perdido não te tira', 'você segue no desafio e o placar mostra quantos dias bateu'], ['trofeu', 'Placar com os amigos', 'vê quem está no desafio com você e em que dia cada um está']],
    am: ['fe', 'di', 'lu'], amT: 'Fernanda, Diego e Lucas já estão', ganha: [['certo', 'Selo de 21 dias no seu perfil'], ['gente', 'Disputa com a Turma do trabalho'], ['brilho', 'Um resumo do Atlas no fim, com o que mudou no seu corpo']] },
  sol14: { img: 'home-azul-montanha', dur: '14', ini: 'seg', p: '640', o: '15 minutos de luz natural antes das 10h da manhã. A luz cedo ajuda o corpo a entender que o dia começou e costuma melhorar o sono da noite.',
    regra: [['anda', 'A pulseira reconhece o tempo ao ar livre', 'pela luz e pelo movimento; se ela não pegar, você confirma com um toque'], ['cal', 'Vale até as 10h', 'depois disso o dia não conta, mas você segue no desafio'], ['lua', 'Você vê o efeito no sono', 'a cada semana o app compara com as suas noites de antes']],
    am: ['ca', 'ju'], amT: 'Carla e Júlia já estão', ganha: [['certo', 'Selo de 14 dias no seu perfil'], ['lua', 'Comparação do seu sono antes e depois'], ['brilho', 'Um resumo do Atlas no fim']] },
  sono8x21: { img: 'home-n-noite-hora-azul', dur: '21', ini: 'seg', p: '3.120', o: 'Dormir 8 horas por noite durante três semanas. Não e sobre ficar na cama: conta o tempo dormindo de verdade, que a pulseira mede.',
    regra: [['lua', 'A pulseira mede o sono sozinha', 'de manhã o dia já aparece como feito ou não'], ['cal', 'Cochilo não conta', 'só a noite principal; uma noite curta não te tira do desafio'], ['trofeu', 'Placar com quem você convidar', 'quem dormiu mais noites completas fica na frente']],
    am: ['ju', 'vo', 'ga'], amT: 'Júlia, Vó Lúcia e Gabi já estão', ganha: [['certo', 'Selo de 21 noites no seu perfil'], ['gente', 'Disputa com a Família'], ['brilho', 'Um resumo do Atlas com o que mudou na sua recuperação']] },
  respira7: { img: 'resp-montanha', dur: '7', ini: 'hoje', p: '2.050', o: 'Uma pausa guiada de 5 minutos por dia, criada pela Dra. Lívia, para baixar o estresse. Pode ser em qualquer hora.',
    regra: [['brilho', 'A pausa fica no app', 'você aperta começar e segue a voz; o dia se marca sozinho no fim'], ['cora', 'A pulseira mostra o efeito', 'o batimento antes e depois de cada pausa'], ['cal', 'Uma por dia', 'se esquecer um dia, você segue no desafio']],
    am: ['di'], amT: 'Diego já está', ganha: [['certo', 'Selo de 7 dias no seu perfil'], ['cora', 'O seu batimento antes e depois, dia a dia'], ['brilho', 'Um resumo do Atlas no fim']] } }
const FIM = {
  fim1: { img: 'home-noite-estrelas', g: 'fam', k: 'Encerrado · 22 de nov', t: 'Dormir antes da meia-noite', dur: '14 noites',
    rk: [['ju', '14 de 14'], ['eu', '12 de 14'], ['vo', '12 de 14'], ['ca', '9 de 14'], ['ro', '7 de 14']], seu: [['12', 'noites'], ['7h38', 'média'], ['8h21', 'melhor']],
    atl: 'A Júlia não falhou uma noite sequer. Você ficou a duas de empatar, e a Vó Lúcia empatou com você sem nem saber que tinha desafio.' },
  fim2: { img: 'atv-estrada', g: 'fac', k: 'Encerrado · 31 de out', t: '100 km em outubro', dur: '31 dias',
    rk: [['eu', '112 km'], ['pe', '104 km'], ['ma', '88 km'], ['ra', '61 km']], seu: [['112', 'km'], ['19', 'corridas'], ['5:42', 'ritmo médio']],
    atl: 'Você venceu com 112 km. O Pedro chegou perto no último fim de semana. O Rafa disse que foi lesão. A pulseira diz que foi sofá.' },
  fim3: { img: 'atv-pista', g: 'trab', k: 'Encerrado · 15 de nov', t: '10 mil passos · 21 dias', dur: '21 dias',
    rk: [['fe', '21 de 21'], ['lu', '19 de 21'], ['eu', '17 de 21'], ['di', '15 de 21'], ['pa', '12 de 21']], seu: [['17', 'dias'], ['10.380', 'média'], ['16.920', 'melhor']],
    atl: 'A Fernanda bateu os 21 dias. Você subiu do 5o para o 3o lugar na última semana, quando começou a voltar a pé do trabalho.' } }
const posDe = (F) => F.rk.findIndex(([id]) => id === 'eu') + 1
const premDz = (x) => { const I0 = DZ_INFO[x.id] || {}, un = x.noite ? 'Noite' : 'Dia', com = x.amigos?.length ? `Com ${x.amigos.length > 1 ? x.amigos.slice(0, -1).join(', ') + ' e ' + x.amigos.at(-1) : x.amigos[0]}. ` : ''
  return prem({ id: x.id, img: I0.img || 'home-azul-montanha', pos: I0.pos, k: `${x.origem && x.origem !== 'BYND' ? x.origem : 'Desafio'} · ${x.dias} ${x.noite ? 'noites' : 'dias'}`, t: x.nome,
    x: com + (I0.x || ''), u: x.comecou ? `${un} ${x.hojeK} de ${x.dias}` : `Começa ${x.comeca}`, bt: x.manual && x.comecou && x.hoje !== 'sim' && x.hoje !== 'nao' ? 'Marcar' : 'Ver' }) }
function pintaParticipando() { const el = $('#dePart'); if (!el) return; const xs = meusDz().sort((a, b) => (ORDEM_DZ.indexOf(a.id) + 99) % 99 - (ORDEM_DZ.indexOf(b.id) + 99) % 99)
  el.innerHTML = `${sec('certo', 'Participando', `${xs.length} ${xs.length === 1 ? 'desafio' : 'desafios'}`)}${xs.map(premDz).join('')}`; $$('.ver', el).forEach((v) => { v.style.cursor = 'default'; v.querySelector('svg')?.remove() }) }
$('#de').innerHTML = `
 <section class="sec de-top" id="dePart"></section>
 <section class="sec">${sec('cal', 'Abertos', 'comecam segunda')}
  ${ABERTOS.map((a) => prem({ id: a.id, img: a.img, k: a.k, t: a.t, x: a.x, u: `${a.p} pessoas`, bt: 'Participar', attr: `data-part="${a.id}"` })).join('')}
 </section>
 <section class="sec">${sec('trofeu', 'Concluídos', '3 desafios')}
  ${Object.entries(FIM).map(([id, F]) => { const w = F.rk[0][0], p = posDe(F)
    return prem({ id, img: F.img, k: `${F.k} · ${GR[F.g].n}`, t: F.t, x: w === 'eu' ? 'Você venceu.' : `${nm(w)} venceu. Você ficou em ${p}${o} de ${F.rk.length}.`, u: `${F.dur}`, bt: 'Resultado', attr: `data-fim="${id}"` }) }).join('')}
 </section>`
$$('#de .ver').forEach((v) => { v.style.cursor = 'default'; v.querySelector('svg')?.remove() })
pintaParticipando()
// Participar / Sair: o botão mostra o que está gravado no caderno único
const pintaPart = () => $$('[data-part]').forEach((b) => { const a = API(), on = !!(a && a.participa(b.dataset.part)); b.classList.toggle('dentro', on); b.textContent = on ? 'Participando' : 'Participar' })
pintaPart()
// mudou o caderno (o Diário marcou, a página do Desafio marcou, entrou/saiu) → a Comunidade se refaz
const repintaDz = () => { pintaSeusDz(); pintaParticipando(); pintaPart() }
addEventListener('storage', (e) => { if (/^bynd-comunidade-v/.test(e.key || '')) repintaDz() })

/* ---------- CONVITES ---------- */
$('#cvLista').innerHTML = [
  ['pri', 'Grupo · Primos', 'Gabi convidou você · 4 pessoas'], [null, 'Desafio · 8 horas de sono', 'Júlia convidou você · começa segunda', 'sono8x21'],
  [null, 'Desafio · Sol pela manhã', 'Carla convidou você · começa segunda', 'sol14'], [null, 'Desafio · 5 minutos de respiração', 'Diego convidou você · 7 dias', 'respira7']]
  .map(([g, t, s, id]) => `<div class="li">${g ? `<span class="gfp" style="background-image:url(${gf(g, 84)})"></span>` : `<span class="li-ic">${I('bandeira', 20)}</span>`}<div class="li-c"><p class="li-t">${t}</p><p class="li-s">${s}</p>
   <div class="cv-bt"><button data-cv="nao">Recusar</button><button class="sim" data-cv="sim" ${id ? `data-cv-id="${id}"` : ''}>Aceitar</button></div></div></div>`).join('')

/* ---------- CONVERSAS ---------- */
const CONV = {
  fam: [
    ['d', 'Segunda, 23 de novembro'],
    ['ro', 'Bom dia, família. Começou a disputa de sono da semana. Quem perder paga a pizza de domingo.', '07:02'],
    ['ju', 'Fechado. Já pode ir separando o dinheiro, pai.', '07:05', 2],
    ['vo', 'O que e disputa de sono? Eu durmo as 21h desde 1985.', '07:31', 4],
    ['eu', 'Vó, a senhora já começa ganhando', '07:40'],
    ['atl', 'Bem-vindos a semana. A regra e simples: ganha a maior média de sono até domingo, e a pulseira conta sozinha. Boa sorte, Roberto. Vai precisar.', '08:00', 3],
    ['d', 'Terça, 24 de novembro'],
    ['ca', 'Dormi 6h20. A série acabou a 1h da manhã, não me julguem.', '06:50'],
    ['ju', 'Julgando.', '06:52', 3],
    ['treino', 'ro', 'Caminhada', 'anda', [['Distância', '4,1', 'km'], ['Tempo', '42', 'min'], ['FC média', '104', '']], '07:15'],
    ['ro', 'Sono não, mas passo eu tenho.', '07:16'],
    ['áudio', 'vo', '0:38', '09:12'],
    ['eu', 'Vó, o áudio cortou bem na parte do fermento', '09:20'],
    ['vo', 'Depois eu mando de novo, querida.', '09:24', 1],
    ['d', 'Quarta, 25 de novembro'],
    ['placar', 'Placar parcial · 2 noites', [['ju', '7h58', 1], ['vo', '7h50', 1], ['eu', '7h36', 1], ['ca', '6h55', 0], ['ro', '6h31', 0]], '06:30'],
    ['ju', 'Segunda colocada e a primeira perdedora, hein', '06:41'],
    ['eu', 'Domingo a gente conversa.', '06:44', 2],
    ['foto', 'ca', '1512621776951-a57141f2eefd', 'Jantar leve hoje. Dizem que ajuda a dormir.', '19:40', 3],
    ['ro', 'Isso e jantar ou e jardim?', '19:52', 4],
    ['d', 'Quinta, 26 de novembro'],
    ['sis', 'Vó Lúcia dormiu 8h31 · a maior noite da semana'],
    ['vo', 'Falei que era só deitar cedo. Ninguém me escuta nessa família.', '08:02', 5],
    ['atl', 'A Vó Lúcia fez 8h31. Sem despertador, sem série, sem desculpa. Respeitem a campeã.', '08:05', 4],
    ['ju', 'Vó, a senhora ta dopando?', '08:10'],
    ['vo', 'Chá de camomila, minha filha.', '08:15', 3],
    ['d', 'Sábado, 28 de novembro'],
    ['treino', 'eu', 'Corrida', 'pes', [['Distância', '5,2', 'km'], ['Tempo', '31', 'min'], ['FC média', '152', '']], '10:20'],
    ['eu', 'Corrida de sábado feita. Hoje eu durmo cedo.', '10:21'],
    ['ro', 'Essa menina ta focada.', '10:40', 1],
    ['foto', 'ju', '1544367567-0f2fcb009e0b', 'Alongamento antes de dormir. A liderança não se mantém sozinha.', '21:30', 2],
    ['d', 'Domingo, 29 de novembro'],
    ['atl', 'Fim da semana: a Júlia venceu com 7h54 de média. Vó Lúcia em 2o, você em 3o. Roberto, a pizza e por sua conta. A pulseira não mente.', '20:00', 6],
    ['ro', 'Recorro da decisão.', '20:05'],
    ['ca', 'Indeferido.', '20:06', 4],
    ['d', 'Ontem'],
    ['ju', 'Nova semana, mesma campeã.', '22:10'],
    ['áudio', 'ca', '0:21', '22:30'],
    ['eu', 'Boa noite, família. Hoje eu deito as 22h.', '22:41', 2],
    ['d', 'Hoje'],
    ['placar', 'Placar da noite', [['ju', '7h54 · sem despertar', 1], ['eu', '7h42 · deitou 23h10', 1], ['vo', '7h31', 1], ['ca', '7h12 · acordou 1 vez', 0], ['ro', '6h48 · dormiu tarde', 0]], '06:30'],
    ['diario'],
    ['nl', '2 mensagens não lidas'],
    ['checkin'],
    ['vo', 'Parabéns, Júlia. Mas a vó tá de olho.', '07:45']],
  fac: [
    ['d', 'Segunda, 23 de novembro'],
    ['pe', 'Quem topa treinar 6h amanhã?', '06:10'],
    ['ra', 'Seis da manhã e crime.', '06:40', 3],
    ['ma', 'Eu topo. Pode ser corrida no parque?', '07:02'],
    ['eu', 'Tô dentro. Portão 3?', '07:05'],
    ['pe', 'Portão 3, 6h. Quem atrasar paga o açaí.', '07:06', 2],
    ['d', 'Terça, 24 de novembro'],
    ['foto', 'pe', '1530143311094-34d807799e8f', 'Prova de vida. 6 km com a Malu e com quem chegou atrasada.', '06:58', 3],
    ['eu', 'Atrasada 4 minutos. Quatro.', '07:10'],
    ['ma', 'Açaí por sua conta.', '07:12', 3],
    ['treino', 'ma', 'Corrida', 'pes', [['Distância', '6,1', 'km'], ['Tempo', '36', 'min'], ['FC média', '158', '']], '07:15'],
    ['atl', 'Três treinos antes das 7h numa terça. Quem diria. Rafa, tudo bem por aí?', '07:30', 4],
    ['ra', 'Tava dormindo. É o meu treino de recuperação.', '09:45', 4],
    ['d', 'Quarta, 25 de novembro'],
    ['foto', 'ra', '1541534741688-6078c6bfb5c5', 'Voltei. Dia de perna.', '18:20', 2],
    ['pe', 'Mentira que o Rafa treinou', '18:30'],
    ['ra', 'A pulseira confirmou, pode chorar.', '18:31', 3],
    ['áudio', 'pe', '0:52', '18:40'],
    ['d', 'Quinta, 26 de novembro'],
    ['treino', 'eu', 'Musculação', 'haltere', [['Tempo', '55', 'min'], ['Calorias', '412', ''], ['FC média', '128', '']], '21:15'],
    ['eu', 'Costas e bíceps. Quatro treinos na semana.', '21:16'],
    ['placar', 'Placar · treinos da semana', [['eu', '4 dias', 1], ['pe', '4 dias', 1], ['ra', '3 dias', 1], ['ma', '2 dias', 0]], '21:30'],
    ['ma', 'Vocês estão loucos, eu tenho prova amanhã', '21:40'],
    ['d', 'Sexta, 27 de novembro'],
    ['ma', 'Passei na prova. Agora eu volto pra disputa.', '12:10', 4],
    ['pe', 'Bora comemorar com um treino', '12:12'],
    ['ra', 'Bora comemorar com uma pizza', '12:13', 3],
    ['d', 'Domingo, 29 de novembro'],
    ['atl', 'Fim de semana: empate entre você e o Pedro com 5 treinos. Pela regra, desempata quem dormiu mais. Você ganhou por 14 minutos de sono.', '20:00', 4],
    ['pe', 'Perder no sono e a pior derrota possível.', '20:04', 3],
    ['d', 'Ontem'],
    ['pe', 'Bora treinar amanhã cedo?', '21:00'],
    ['ra', 'Já disse que seis da manhã e crime.', '21:02', 2],
    ['eu', 'Eu vou. Portão 3.', '21:05'],
    ['d', 'Hoje'],
    ['treino', 'pe', 'Corrida', 'pes', [['Distância', '7,0', 'km'], ['Tempo', '40', 'min'], ['FC média', '155', '']], '06:50'],
    ['pe', 'Sete quilômetros. Hoje eu desempato.', '06:52', 2],
    ['nl', '1 mensagem não lida'],
    ['foto', 'ma', '1490645935967-10de6ba17061', 'Café pos-treino. Vou alcançar vocês.', '07:30']],
  trab: [
    ['d', 'Segunda, 23 de novembro'],
    ['fe', 'Bom dia, time. Começou a disputa de passos. Reunião em pé conta?', '09:02'],
    ['lu', 'Conta se você andar em volta da mesa.', '09:05', 3],
    ['di', 'Eu vou de escada a semana toda. Anotem.', '09:10'],
    ['atl', 'Anotado, Diego. São 4 andares. Vou te lembrar todo dia.', '09:15', 4],
    ['pa', 'Almoço no restaurante da esquina ou no do outro quarteirão? Pelo bem dos passos.', '12:40'],
    ['eu', 'Outro quarteirão. Pelo bem dos passos.', '12:41', 2],
    ['d', 'Terça, 24 de novembro'],
    ['áudio', 'di', '0:17', '08:30'],
    ['lu', 'O Diego mandou um áudio ofegante da escada', '08:31', 4],
    ['treino', 'fe', 'Caminhada', 'anda', [['Distância', '5,8', 'km'], ['Tempo', '62', 'min'], ['Passos', '7.420', '']], '17:50'],
    ['fe', 'Voltei a pé pra casa. 12.140 hoje.', '17:51', 4],
    ['d', 'Quarta, 25 de novembro'],
    ['placar', 'Placar · média de passos', [['fe', '11.980', 1], ['lu', '9.870', 1], ['di', '9.020', 1], ['eu', '8.410', 0], ['pa', '6.300', 0]], '18:00'],
    ['pa', 'Gente, eu trabalho de casa, isso e injusto.', '18:05'],
    ['lu', 'Passeia com o cachorro mais vezes.', '18:06'],
    ['pa', 'Eu não tenho cachorro.', '18:07'],
    ['lu', 'Adota.', '18:07', 5],
    ['d', 'Quinta, 26 de novembro'],
    ['foto', 'eu', '1486218119243-13883505764c', 'Reunião caminhando no parque. Recomendo muito.', '13:10', 3],
    ['di', 'Que inveja. Eu to preso em call.', '13:20'],
    ['fe', 'Call da pra fazer andando, Diego.', '13:22', 3],
    ['d', 'Ontem'],
    ['lu', 'Faltam 2 dias. A Fernanda já ganhou, a briga e pelo segundo lugar.', '19:00'],
    ['eu', 'O segundo e meu.', '19:05'],
    ['di', 'Só se eu quebrar a perna na escada.', '19:06', 2],
    ['d', 'Hoje'],
    ['sis', 'Você passou de 8 mil passos antes das 10h'],
    ['fe', 'Olha quem acordou cedo', '10:12', 1]],
  pri: [
    ['d', 'Terça, 24 de novembro'],
    ['ga', 'Primos, disputa de sono. Quem perder leva a sobremesa no Natal.', '22:10'],
    ['th', 'Fechado. Eu durmo muito bem.', '22:12'],
    ['la', 'Você dorme as 3h, Thiago.', '22:13', 2],
    ['th', 'Mas durmo bem.', '22:14', 3],
    ['d', 'Quarta, 25 de novembro'],
    ['placar', 'Placar da noite', [['ga', '7h48', 1], ['eu', '7h42', 1], ['la', '7h05', 1], ['th', '5h52', 0]], '08:00'],
    ['ga', 'Thiago, 5h52?', '08:10'],
    ['th', 'Era final do campeonato. Tinha que assistir.', '08:30'],
    ['atl', 'Thiago, o campeonato acabou. O seu sono também.', '08:32', 4],
    ['áudio', 'la', '0:33', '12:00'],
    ['d', 'Sexta, 27 de novembro'],
    ['foto', 'la', '1506126613408-eca07ce68773', 'Meditação antes de dormir. Hoje eu passo a Gabi.', '21:00', 2],
    ['eu', 'Vou fazer igual.', '21:10'],
    ['d', 'Domingo, 29 de novembro'],
    ['foto', 'th', '1512621776951-a57141f2eefd', 'Almoço na casa da vo. Fui o primeiro a chegar, isso conta?', '12:30', 3],
    ['ga', 'Não conta.', '12:31', 2],
    ['d', 'Ontem'],
    ['th', 'Boa noite, primos. Hoje e antes da meia-noite.', '23:58'],
    ['ga', 'Faltaram 2 minutos pra mentira.', '23:59', 3],
    ['d', 'Hoje'],
    ['th', 'Dormi 7h02. Respeitem.', '07:20', 1]] }
const ATL_VIVO = {
  fam: ['Placar ao vivo: a Júlia está 12 minutos na sua frente. Faltam 3 noites, dá para virar.', 'Roberto, último lugar de novo. A Vó Lúcia mandou dizer que tem chá de camomila sobrando.'],
  fac: ['Pedro, 7 km antes das 7h. Agora ele está a um treino de você. Quem treinar amanhã cedo leva a semana.', 'Rafa, seis da manhã não e crime. Eu conferi.'],
  trab: ['A Fernanda passou de 12 mil passos pela terceira vez na semana. O segundo lugar está a 1.460 passos de você.', 'Diego, a escada continua lá. São 4 andares. Eu contei.'],
  pri: ['A Gabi lidera o sono com 7h48, mas você está só 6 minutos atras.', 'Thiago, 7h02 e um recorde pessoal. Respeitado.'] }
const ATL_RESP = ['Anotado. Vou cobrar.', 'Gostei da confiança. A pulseira vai conferir.', 'Mensagem recebida. O placar também está lendo.']
const hrs = (h, eu) => `<span class="hr">${h}${eu ? ' ✓✓' : ''}</span>`
const rc = (n) => n ? `<span class="rc">${I('cora', 12)}<b>${n}</b></span>` : ''
// 04/12 (Luiz): o Atlas no chat usa o SÍMBOLO da BYND (o mesmo do botão central do menu e do Assistente), pequeno, no traço do app, sem círculo
const SIMB = '<svg class="simb-atl" viewBox="40 -20 430 450" aria-hidden="true"><g fill="none" stroke="currentColor" stroke-width="34" stroke-linejoin="round" stroke-linecap="round"><path d="M397,94.6 L294,203 L414.5,291"/><path d="M266.4,380.6 L243.2,233 L99.7,274.9"/><path d="M98.7,118.9 L237.8,173.8 L274.4,28.9"/></g></svg>'
const atlAv = () => `<span class="av atl" style="width:28px;height:28px">${SIMB}</span>`
// 04/12 (Luiz): embaixo de cada fala do Atlas, as 3 ações da IA iguais às do Assistente: Copiar · Gostei · Não gostei (o voto fica salvo por mensagem)
const VOTOS = 'bynd-atlas-votos', chaveAtl = (t) => { let h = 0; for (const c of t) h = (h * 31 + c.charCodeAt(0)) | 0; return 'm' + (h >>> 0).toString(36) }
const leVotos = () => { try { return JSON.parse(localStorage.getItem(VOTOS)) || {} } catch (e) { return {} } }
const i15 = (d) => `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`
const IC_COP = '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V5a1 1 0 0 0-1-1H5a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h3"/>', IC_OK = '<path d="M5 12.5l4.5 4.5L19 7.5"/>'
const IC_UP = '<path d="M7 11v9H4v-9zM7 11l4-7a2 2 0 0 1 3 2l-1 4h6a2 2 0 0 1 2 2.3l-1.2 6A2 2 0 0 1 17.8 20H7"/>', IC_DN = '<path d="M17 13V4h3v9zM17 13l-4 7a2 2 0 0 1-3-2l1-4H5a2 2 0 0 1-2-2.3l1.2-6A2 2 0 0 1 6.2 4H17"/>'
const reac = (t) => { const k = chaveAtl(t.replace(/<[^>]+>/g, '')), v = leVotos()[k] || 0
  return `<div class="reac" data-reac="${k}"><button type="button" aria-label="Copiar" data-copia>${i15(IC_COP)}</button><button type="button" aria-label="Gostei" data-voto="1" class="${v === 1 ? 'on' : ''}">${i15(IC_UP)}</button><button type="button" aria-label="Não gostei" data-voto="-1" class="${v === -1 ? 'on' : ''}">${i15(IC_DN)}</button></div>` }
const pal2 = (t) => t.split(' ').map((w, k) => `<span style="--k:${k}">${w}</span>`).join(' ')
const quem = (e) => ['d', 'sis', 'nl'].includes(e[0]) ? null : ['atl', 'placar'].includes(e[0]) ? 'atl' : e[0] === 'diario' ? 'ca' : e[0] === 'checkin' ? 'ju' : ['foto', 'treino', 'áudio'].includes(e[0]) ? e[1] : e[0]
const onda = (dur) => { let s = '', x = 0; const n = 28; for (let k = 0; k < n; k++) { const h = 4 + Math.round(Math.abs(Math.sin(k * 1.7 + dur.length) * 14) + (k % 3) * 2); s += `<rect x="${x}" y="${(24 - h) / 2}" width="2" height="${h}" rx="1"/>`; x += 4 } return `<svg class="ond" viewBox="0 0 ${n * 4} 24">${s}</svg>` }
function bolha(e, cont, ult) {
  const t = e[0], q = quem(e), eu = q === 'eu', isAtl = q === 'atl'
  const nome = q && !eu && !cont ? `<span class="nm" style="color:${isAtl ? 'var(--laranja)' : COR[q]}">${isAtl ? 'Atlas' : nm(q)}</span>` : ''
  // classe de agrupamento (iMessage)
  const grp = cont ? (ult ? 'grp-ult' : 'grp-mid') : (!ult ? 'grp-pri' : '')
  const lado = (b, r) => eu ? `<div class="m eu ${grp} ${r ? 'rcm' : ''}">${b}</div>` : `<div class="m ${cont ? 'mcont' : ''} ${grp} ${r ? 'rcm' : ''}">${ult ? (isAtl ? atlAv() : av(q, 28)) : '<span class="av-v"></span>'}${b}</div>`
  if (t === 'd') return `<span class="dia">${e[1]}</span>`
  if (t === 'sis') return `<span class="sis">${e[1]}</span>`
  if (t === 'nl') return `<span class="nl">${e[1]}</span>`
  // Atlas SEM balao: texto direto na tela (como a pagina do Atlas, 207.png)
  if (t === 'atl') return `<div class="m atl-dir ${e[3] ? 'rcm' : ''}">${atlAv()}<div class="atl-msg"><span class="nm">Atlas</span><p>${e[1]}</p>${hrs(e[2])}${rc(e[3])}${reac(e[1])}</div></div>`
  if (t === 'placar') return lado(`<div class="bal atl-b">${nome}<span class="k">${e[1]}</span>${e[2].map(([id, tx, ok], k) => `<div class="rl"><span class="p">${k + 1}</span>${av(id, 22)}<span class="n">${nm(id)}</span><span class="tx">${tx}</span>${ok ? I('ok', 14, 'color:var(--verde)') : I('x', 14, 'color:var(--tx45)')}</div>`).join('')}${hrs(e[3])}</div>`)
  if (t === 'foto') return lado(`<div class="bal ft ${eu ? 'meu' : ''}">${nome ? `<div class="ft-nm">${nome}</div>` : ''}<img loading="lazy" decoding="async" alt="" src="${UN(e[2], 560, 640)}"><p>${e[3]}</p>${hrs(e[4], eu)}${rc(e[5])}</div>`, e[5])
  if (t === 'treino') return lado(`<div class="bal tr ${eu ? 'meu' : ''}">${nome}<span class="k">${I(e[3])}Treino · ${e[2]}</span><div class="ns">${e[4].map(([r, v, u]) => `<span>${r}<b>${v}${u ? `<small>${u}</small>` : ''}</b></span>`).join('')}</div>${hrs(e[5], eu)}</div>`)
  if (t === 'áudio') return lado(`<div class="bal au ${eu ? 'meu' : ''}">${nome}<div class="au-l"><button class="au-p" data-audio aria-label="Ouvir áudio"><svg viewBox="0 0 24 24"><path d="M8 5.5v13l10.5-6.5z"/></svg></button>${onda(e[2])}<span class="au-d">${e[2]}</span></div>${hrs(e[3], eu)}</div>`)
  if (t === 'diario') return lado(`<div class="bal">${nome}<span class="k vd">${I('lapis')}Diario · marcado</span><p>Carla marcou o dia 5 de 30 sem álcool</p><div class="ns"><span>Sequência<b>5<small>dias</small></b></span><span>VFC<b>59<small>ms</small></b></span></div>${hrs('07:12')}</div>`)
  if (t === 'checkin') return lado(`<div class="bal ci">${nome ? `<div class="ft-nm">${nome}</div>` : ''}<div class="fo" style="background-image:url(/img/ler-sono.webp)"><span class="sl">STORY · 24H</span></div><div class="in"><span class="k">${I('lua')}Check-in · Sono</span><p>Dormi 8h02. Passei você, hein.</p><div class="ns"><span>Sono<b>8h02</b></span><span>Nota<b>88</b></span></div><div class="re"><button class="on" data-forca>${I('cora', 16)}Dar forca · 2</button><span>vista por 4 · 07:40</span></div></div></div>`)
  return lado(`<div class="bal ${eu ? 'meu' : ''}">${nome}<p>${e[1]}</p>${hrs(e[2], eu)}${rc(e[3])}</div>`, e[3])
}
function msgsHtml(g) { const L = CONV[g] || []; return L.map((e, i) => { const q = quem(e), ant = L[i - 1] && quem(L[i - 1]), prox = L[i + 1] && quem(L[i + 1]); return bolha(e, q && q === ant, q !== prox) }).join('') }
function conversa(g) {
  const G = GR[g] || GR.fam
  return `<div class="chat-fundo"></div><div class="rola">
  <div class="ch-cab"><div class="ch-l"><button class="cab-l" data-volta aria-label="Voltar">${I('volta', 22)}</button><span class="gt"><span class="ft" style="background-image:url(${gf(g, 84)})"></span><span><b>${G.n}</b><small id="chQuem" data-q="${G.quem}">${G.quem}</small></span></span><button class="cab-r" aria-label="Dados do grupo" data-toast="Abriria os dados do grupo">${I('pontos', 22)}</button></div>
   <div class="fixo" data-placar="${g}">${I('trofeu', 20)}<span class="t"><b>Disputa de ${G.disp} · semana</b><small>${G.rk.slice(0, 3).map(([id, v]) => `${id === 'eu' ? 'você' : nm(id)} ${v}`).join(' · ')}</small></span><span class="v num">${G.pos[0]}${o}<small>de ${G.pos[1]}</small></span></div></div>
  <div class="msgs" id="msgs">${msgsHtml(g)}</div></div>
 <div class="cx-pe"></div>
 <form class="cx" id="cx"><textarea rows="1" placeholder="Mensagem" aria-label="Mensagem"></textarea><div class="cx-l"><button type="button" class="cx-r" data-clipe aria-label="Anexar">${I('clipe', 20)}</button><button type="button" class="cx-r" data-cheia="camera" aria-label="Câmera">${I('cam', 20)}</button><button type="submit" class="cx-a" aria-label="Falar">${I('mic', 19)}</button></div></form>
 <div class="mf" id="mf"><div class="mf-veu" data-fecha-mf></div><div class="mf-p"><div class="mf-tt">Enviar para ${G.n}</div><div class="mf-l">
  <button class="lj" data-mf="camera">Postar como story${I('brilho')}</button>
  <button data-mf="camera">Câmera${I('cam')}</button>
  <button data-mf="galeria">Galeria${I('img')}</button>
  <button data-mf="novo">Um número do seu dia${I('numero')}</button>
 </div></div></div>`
}
const ATL = { tm: [], g: null }
function atlasFala(c, textos, atraso = 700) {
  const ms = $('#msgs', c), r = $('.rola', c), sub = $('#chQuem', c), q0 = sub.textContent
  const desce = () => requestAnimationFrame(() => { if (r.scrollHeight - r.scrollTop - r.clientHeight < 260) r.scrollTo({ top: r.scrollHeight, behavior: 'smooth' }) })
  let t = atraso
  textos.forEach((tx, k) => {
    ATL.tm.push(setTimeout(() => { const d = document.createElement('div'); d.className = 'm novo dig-m'; d.innerHTML = `${atlAv()}<div class="bal dig"><i></i><i></i><i></i></div>`; ms.append(d); sub.textContent = 'Atlas está digitando...'; sub.classList.add('lj'); desce() }, t))
    t += 1300 + Math.min(1400, tx.length * 14)
    ATL.tm.push(setTimeout(() => { const d = $('.dig-m', ms); if (!d) return
      const h = new Date().toTimeString().slice(0, 5), b = document.createElement('div'); b.className = 'm atl-dir novo'
      b.innerHTML = `${atlAv()}<div class="atl-msg vivo"><span class="nm">Atlas</span><p class="pal">${pal2(tx)}</p>${hrs(h)}${reac(tx)}</div>`
      d.replaceWith(b); requestAnimationFrame(() => requestAnimationFrame(() => b.classList.add('on'))); sub.textContent = q0; sub.classList.remove('lj'); desce() }, t))
    t += 900
  })
}
const calaAtlas = () => { ATL.tm.forEach(clearTimeout); ATL.tm = []; $$('#conv .dig-m').forEach((d) => d.remove()); const s = $('#chQuem'); if (s?.dataset.q) { s.textContent = s.dataset.q; s.classList.remove('lj') } }
function ligaConversa(c, g) {
  const f = $('#cx', c), ta = $('textarea', f), ac = $('.cx-a', f); let resp = 0
  const troca = () => { const t = ta.value.trim(); ac.innerHTML = t ? I('sobe', 19) : I('mic', 19); ac.setAttribute('aria-label', t ? 'Enviar' : 'Falar'); ta.style.height = 'auto'; ta.style.height = Math.min(96, ta.scrollHeight) + 'px' }
  ta.addEventListener('input', troca)
  ta.addEventListener('keydown', (e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); f.requestSubmit() } })
  const CH = 'bynd-chat-' + g, lerCh = () => { try { return JSON.parse(localStorage.getItem(CH)) || [] } catch (e) { return [] } }
  const poe = (t, h, novo) => { const d = document.createElement('div'); d.className = 'm eu' + (novo ? ' novo' : ''); d.innerHTML = `<div class="bal meu"><p></p><span class="hr"></span></div>`; $('p', d).textContent = t; $('.hr', d).textContent = h + ' ✓'; $('#msgs', c).append(d) }
  lerCh().forEach((m) => poe(m.t, m.h, false))
  f.addEventListener('submit', (e) => { e.preventDefault(); const t = ta.value.trim(); if (!t) { toast('Segure para gravar um áudio'); return }
    const h = new Date().toTimeString().slice(0, 5); poe(t, h, true); try { const L = lerCh(); L.push({ t, h, em: Date.now() }); localStorage.setItem(CH, JSON.stringify(L.slice(-200))) } catch (e) {}
    ta.value = ''; troca(); const r = $('.rola', c); r.scrollTo({ top: r.scrollHeight, behavior: 'smooth' })
    if (resp < 1) { resp++; atlasFala(c, [ATL_RESP[Math.floor(Math.random() * ATL_RESP.length)]], 900) } })
  atlasFala(c, ATL_VIVO[g] || [], 900)
}

/* ---------- FOLHA GRANDE DE VIDRO ---------- */
const fl = document.createElement('div'); fl.className = 'fl'; fl.id = 'fl'; fl.setAttribute('aria-hidden', 'true')
fl.innerHTML = `<div class="fl-veu" data-fecha-fl></div><div class="fl-f" role="dialog"><div class="fl-cab"><i class="fl-al"></i><button class="fl-x" data-fecha-fl aria-label="Fechar">${I('x', 22)}</button><h2 id="flT"></h2><span></span></div>
 <div class="fl-rola" id="flR"></div><div class="fl-pe" id="flP"></div></div>`
document.body.append(fl)
function abreFolha(titulo, corpo, pe) {
  $('#flT').textContent = titulo; $('#flR').innerHTML = corpo; $('#flP').innerHTML = pe || ''; $('#flR').scrollTop = 0; $('#flR').classList.remove('esf')
  fl.classList.toggle('sem-pe', !pe); fl.style.setProperty('--arr', '0px'); acorda(fl); fl.classList.add('on'); fl.setAttribute('aria-hidden', 'false'); sincDock()
}
function fechaFolha() { fl.classList.remove('on'); dorme(fl, 500); fl.setAttribute('aria-hidden', 'true'); fl.style.removeProperty('--arr'); sincDock() }
{ const r = $('#flR'); let pend = false; r.addEventListener('scroll', () => { if (pend) return; pend = true; requestAnimationFrame(() => { pend = false; r.classList.toggle('esf', r.scrollTop > 2) }) }, { passive: true }) }
{ const cab = $('.fl-cab', fl), f = $('.fl-f', fl); let y0 = null, dy = 0
  cab.addEventListener('pointerdown', (e) => { if (e.target.closest('button')) return; y0 = e.clientY; dy = 0; f.style.transition = 'none'; cab.setPointerCapture(e.pointerId) })
  cab.addEventListener('pointermove', (e) => { if (y0 === null) return; dy = Math.max(0, e.clientY - y0); f.style.transform = `translateY(${dy}px)` })
  const solta = () => { if (y0 === null) return; y0 = null; f.style.transition = ''; f.style.transform = ''; if (dy > 110) fechaFolha() }
  cab.addEventListener('pointerup', solta); cab.addEventListener('pointercancel', solta) }
const pilhaAv = (ids) => `<span class="pilha">${ids.map((id) => av(id, 32)).join('')}</span>`
const flHero = (img, k, t) => `<div class="fl-hero" style="--im:url(/img/${img}.webp)"><span class="prem-k">${k}</span><h3>${t}</h3></div>`
function folhaParticipar(id) {
  const a = ABERTOS.find((x) => x.id === id) || ABERTOS[0], S = SOBRE[a.id], já = $(`[data-part="${a.id}"]`)?.classList.contains('dentro')
  abreFolha(a.t, `${flHero(S.img, a.k, a.t)}
   <p class="fl-o">${S.o}</p>
   <div class="fl-3"><span><b class="num">${S.dur}</b>dias</span><span><b>${S.ini === 'hoje' ? 'hoje' : 'segunda'}</b>começa</span><span><b class="num">${S.p}</b>pessoas</span></div>
   <p class="rot">Como a pulseira confere</p>
   <div class="fl-ls">${S.regra.map(([ic, t, s]) => `<div class="fl-li">${I(ic, 20)}<span><b>${t}</b><small>${s}</small></span></div>`).join('')}</div>
   <p class="rot">Quem já está</p>
   <div class="fl-am">${pilhaAv(S.am)}<span><b>${S.amT}</b><small>e mais ${(+S.p.replace('.', '') - S.am.length).toLocaleString('pt-BR')} pessoas</small></span></div>
   <p class="rot">O que você ganha</p>
   <div class="fl-ls">${S.ganha.map(([ic, t]) => `<div class="fl-li">${I(ic, 20)}<span><b>${t}</b></span></div>`).join('')}</div>
   <p class="fl-nota">Você pode sair quando quiser. Ninguém vê os seus números além do placar do desafio.</p>`,
  `<button class="bt-v" data-fecha-fl>Agora não</button><button class="bt" data-entra="${a.id}">${já ? 'Sair do desafio' : 'Participar'}</button>`)
}
function folhaResultado(id) {
  const F = FIM[id], p = posDe(F), w = F.rk[0][0], G = GR[F.g], pc = pctRk({ rk: F.rk.map(([i, v]) => [i, v.split(' ')[0]]) })
  abreFolha('Resultado', `${flHero(F.img, `${F.k} · ${G.n}`, F.t)}
   <div class="fl-win"><span class="fl-win-a">${av(w, 64)}<i>${I('trofeu', 14)}</i></span><b>${w === 'eu' ? 'Você venceu' : `${nm(w)} venceu`}</b><small>${F.rk[0][1]} · ${G.n}</small></div>
   <div class="fl-3"><span><b class="num">${p}${o}</b>de ${F.rk.length}</span>${F.seu.slice(0, 2).map(([v, r]) => `<span><b class="num">${v}</b>${r}</span>`).join('')}</div>
   <p class="rot">Placar final</p>
   <div class="rk">${F.rk.map(([i, v], k) => linhaRk(i, v, pc[k], k)).join('')}</div>
   <div class="fl-atl">${atlAv()}<p><span class="nm" style="color:var(--laranja)">Atlas</span>${F.atl}</p></div>`,
  `<button class="bt-v" data-fecha-fl>Fechar</button><button class="bt" data-revanche="${G.n}">Revanche</button>`)
}
function folhaPlacar(g) {
  const G = GR[g]
  abreFolha(G.n, `<div class="fl-g"><span class="gfp" style="background-image:url(${gf(g, 112)})"></span><span><b>${G.tit}</b><small>${G.med} · termina domingo</small></span></div>
   <div class="fl-3"><span><b class="num">${G.pos[0]}${o}</b>de ${G.pos[1]}</span><span><b class="num">3</b>dias para o fim</span><span><b>${G.disp}</b>disputa</span></div>
   <p class="rot">Placar da semana</p><div class="rk">${rkTodo(G)}</div>
   <div class="fl-atl">${atlAv()}<p><span class="nm" style="color:var(--laranja)">Atlas</span>${(ATL_VIVO[g] || [''])[0]}</p></div>`,
  `<button class="bt-v" data-fecha-fl>Fechar</button><button class="bt" data-abre-grupo="${g}">Abrir conversa</button>`)
}

/* ---------- NOVO STORY ---------- */
const barras = (v, W, H, mx, real) => { const bw = real ? 8 : 6, dx = (W - (real ? 48 : 12)) / 6; return v.map((n, i) => { const h = Math.max(2, n / mx * (H - 4)), x = (real ? 10 : 6) + i * dx; return `<rect class="br" style="transition-delay:${.15 + i * .07}s" x="${x - bw / 2}" y="${H - h}" width="${bw}" height="${h}" rx="${bw / 2}" fill="${i === 6 ? '#f4f5f7' : 'rgba(244,245,247,.28)'}"/>` }).join('') }
const MODELOS = [
  { f: 'atv-azul1', h: `<span class="lg ad">BYND</span><div class="ad-num"><span class="selo ad">Passos hoje</span><span class="n ad d2" data-conta="6240">0</span><p class="t13 ad d3">Corrida leve antes do trabalho</p></div>` },
  { f: 'atv-azul1', h: `<span class="lg ad">BYND</span><div class="ad-anel"><svg viewBox="0 0 132 132"><circle cx="66" cy="66" r="60" fill="none" stroke="rgba(255,255,255,.16)" stroke-width="2"/><circle class="ring" pathLength="1" style="--o:.22" cx="66" cy="66" r="60" fill="none" stroke="#f4f5f7" stroke-width="2.5" stroke-linecap="round"/></svg><div class="ctr"><span class="n" data-conta="6240">0</span><span class="selo am">78% da meta</span></div></div><p class="ad-pe ad d3">passos hoje · faltam 1.760</p>` },
  { f: 'atv-azul1', h: `<span class="lg ad">BYND</span><div class="ad-sem ad"><span class="n" data-conta="6240">0</span><span class="n"><small>passos hoje</small></span><svg viewBox="0 0 176 46" preserveAspectRatio="none">${barras([7.2, 8.9, 6.1, 9.4, 8.0, 11.3, 6.24], 176, 46, 12)}</svg></div>` },
  { f: 'home-azul-lago', h: `<span class="lg ad">BYND</span><div class="ad-seq"><span class="n ad" data-conta="18">0</span><p class="t13 ad d2">dias sem álcool, de 30</p><div class="dots ad d3">${Array.from({ length: 30 }, (_, k) => `<i class="${k < 17 ? 'f' : k === 17 ? 'h' : ''}" style="transition-delay:${.4 + k * .035}s"></i>`).join('')}</div></div>` },
  { f: 'ler-sono', h: `<span class="lg ad">BYND</span><div class="ad-sono"><span class="selo ad am">Sono · 96% da meta</span><span class="n ad d2" data-conta="462" data-fmt="h">0h00</span><svg viewBox="0 0 172 48" preserveAspectRatio="none"><path class="trc" pathLength="1" d="M0 10H18V26H34V38H52V26H64V10H80V30H100V44H116V26H132V12H150V30H172" fill="none" stroke="#f4f5f7" stroke-width="1.6" stroke-linejoin="round"/></svg></div>` }]
const curto = (n) => n.replace('Amigos da faculdade', 'Faculdade').replace('Turma do trabalho', 'Trabalho')
function montaNovo() {
  $('#novo').innerHTML = `<div class="ns-fundo"></div><div class="ns-veu"></div>
 <div class="ns-top"><button class="vb" data-volta-cheia aria-label="Voltar">${I('volta', 22)}</button><button class="vb" data-fecha-tudo aria-label="Fechar">${I('x', 22)}</button></div>
 <div class="fsob"><i class="al"></i><div class="fsob-t">Novo story · hoje</div>
  <div class="car" id="car">${MODELOS.map((m, k) => `<div class="car-sl"><div class="art" style="background-image:url(/img/${m.f}.webp)">${m.h}</div></div>`).join('')}</div>
  <div class="pts">${MODELOS.map((m, k) => `<i class="${k ? '' : 'on'}"></i>`).join('')}</div>
  <button class="tg" data-tg><span>Remover o fundo da imagem<small>fica só o adesivo, para por sobre outra foto</small></span><i></i></button>
  <p class="rot">Enviar para</p>
  <div class="gs">${Object.keys(GR).map((g, k) => `<div class="g ${k < 2 ? 'on' : ''}" data-g><div class="gf"><span style="background-image:url(${gf(g, 112)})"></span><i class="ok">${I('ok')}</i></div><span class="st-n">${curto(GR[g].n)}</span></div>`).join('')}</div>
  <button class="bt" data-env>Compartilhar em 2 grupos</button>
 </div>`
  const car = $('#car'); let tm; car.addEventListener('scroll', () => { clearTimeout(tm); tm = setTimeout(() => ativa(car, Math.round(car.scrollLeft / car.clientWidth)), 90) }, { passive: true })
  setTimeout(() => ativa(car, 0), 260)
}
const ativa = (car, k) => { $$('.car-sl', car).forEach((s, j) => { if (j === k && !s.classList.contains('on')) { s.classList.add('on'); conta(s, .15) } else if (j !== k) s.classList.remove('on') })
  $$('#novo .pts i').forEach((p, j) => p.classList.toggle('on', j === k)) }
const fmt = (v, f) => f === 'h' ? `${Math.floor(v / 60)}h${String(Math.round(v % 60)).padStart(2, '0')}` : f === 'dec' ? v.toFixed(1).replace('.', ',') : Math.round(v).toLocaleString('pt-BR')
const conta = (root, dl = 0) => $$('[data-conta]', root).forEach((e) => {
  const alvo = +e.dataset.conta, f = e.dataset.fmt, comD = e.closest('[style*="--d"]'), d0 = comD ? parseFloat(getComputedStyle(comD).getPropertyValue('--d')) || 0 : 0
  const t0 = performance.now() + (d0 + dl) * 1000, dur = 1300; e.textContent = fmt(0, f)
  const passo = (t) => { const p = Math.min(1, Math.max(0, (t - t0) / dur)), k = 1 - Math.pow(1 - p, 3); e.textContent = fmt(alvo * k, f); if (p < 1) requestAnimationFrame(passo) }; requestAnimationFrame(passo) })

/* ---------- VER STORIES: por pessoa como Instagram (barras = stories DESSA pessoa; toque troca; arrastar fecha) ---------- */
const pal = (t) => t.split(' ').map((w, k) => `<span style="--k:${k}">${w}</span>`).join(' ')
/* graficos adaptados de /mockups/stories-v2 */
const suave = (p) => { let d = `M${p[0][0].toFixed(1)},${p[0][1].toFixed(1)}`; for (let i = 0; i < p.length - 1; i++) { const a = p[i - 1] || p[i], b = p[i], c = p[i + 1], e = p[i + 2] || c; d += ` C${(b[0] + (c[0] - a[0]) / 6).toFixed(1)},${(b[1] + (c[1] - a[1]) / 6).toFixed(1)} ${(c[0] - (e[0] - b[0]) / 6).toFixed(1)},${(c[1] - (e[1] - b[1]) / 6).toFixed(1)} ${c[0].toFixed(1)},${c[1].toFixed(1)}` } return d }
function hipno() {
  const SEG = [[2,20],[3,45],[2,30],[1,15],[2,25],[3,40],[2,35],[1,25],[2,30],[3,20],[2,40],[1,30],[2,35],[1,30],[2,24],[1,26],[0,4]], DUR = 474
  const W = 342, PL = 70, ROW = 38, NOME = ['Acordado', 'REM', 'Leve', 'Profundo'], xx = (m) => PL + m / DUR * (W - PL - 2), y = (e) => e * ROW + ROW / 2
  let s = NOME.map((n, e) => `<rect x="${PL - 6}" y="${y(e) - ROW / 2 + 3}" width="${W - PL + 6}" height="${ROW - 6}" rx="8" fill="rgba(255,255,255,.035)"/><text x="0" y="${y(e) + 4}" font-size="11.5" font-family="Urbanist" fill="rgba(244,245,247,.6)">${n}</text>`).join('')
  let t = 0; SEG.forEach(([e, d], k) => { const nx = SEG[k + 1]
    s += `<rect class="sv-bl" style="--d:${(.7 + k * .075).toFixed(3)}s" x="${xx(t)}" y="${y(e) - 10}" width="${Math.max(2, xx(t + d) - xx(t))}" height="20" rx="5" fill="${e === 0 ? '#FF6900' : '#f4f5f7'}" fill-opacity="${e === 3 ? 1 : e === 0 ? 1 : .82}"/>`
    if (nx) s += `<rect class="sv-fd" style="--d:${(.75 + k * .075).toFixed(3)}s" x="${xx(t + d) - .5}" y="${Math.min(y(e), y(nx[0])) - 1}" width="1" height="${Math.abs(y(e) - y(nx[0])) + 2}" fill="rgba(255,255,255,.28)"/>`
    t += d })
  return `<svg class="g" width="${W}" height="${ROW * 4}" viewBox="0 0 ${W} ${ROW * 4}">${s}</svg>`
}
function fcCurva(W, H) {
  const lo = 90, hi = 185, n = 64, s = []
  for (let i = 0; i < n; i++) { const t = i / (n - 1); let v = t < .12 ? 98 + t / .12 * 50 : t > .9 ? 150 - (t - .9) / .1 * 32 : 146 + 8 * Math.sin(t * 19) + 5 * Math.sin(t * 47)
    if (t > .55 && t < .66) v += 28 * Math.sin((t - .55) / .11 * Math.PI); s.push(v) }
  const X = (i) => i / (n - 1) * W, Y = (v) => 8 + (1 - (v - lo) / (hi - lo)) * (H - 16)
  const p = s.map((v, i) => [X(i), Y(v)]), d = suave(p), iM = s.indexOf(Math.max(...s))
  const zonas = [[120, '120'], [150, '150'], [170, '170']].map(([v, z]) => `<line x1="0" x2="${W}" y1="${Y(v)}" y2="${Y(v)}" stroke="rgba(255,255,255,.07)" stroke-dasharray="2 5"/><text x="${W - 2}" y="${Y(v) - 5}" text-anchor="end" font-size="11" font-family="Urbanist" fill="rgba(244,245,247,.4)">${v}</text>`).join('')
  return `<div style="position:relative"><svg class="g borda" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><defs><linearGradient id="aFc" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF6900" stop-opacity=".26"/><stop offset="1" stop-color="#FF6900" stop-opacity="0"/></linearGradient></defs>${zonas}
   <path class="sv-fd" style="--d:1.6s" d="${d} L${W},${H} L0,${H}Z" fill="url(#aFc)"/>
   <path class="sv-desenha" pathLength="1" style="--d:.5s;--t:2s" d="${d}" fill="none" stroke="#FF6900" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/></svg>
   <span class="sv-ponto" style="--d:.5s;--t:2s;offset-path:path('${d}')"></span>
   <span class="sv-fd" style="--d:2.4s;position:absolute;left:${p[iM][0] - 30}px;top:${p[iM][1] - 26}px;font:500 13px Urbanist;color:var(--tx)">max ${Math.round(s[iM])}</span></div>`
}
function anelSvg(prog, cor, r) {
  r = r || 92
  return `<svg width="${r * 2 + 16}" height="${r * 2 + 16}" viewBox="0 0 ${r * 2 + 16} ${r * 2 + 16}" style="position:absolute;inset:0;margin:auto;transform:rotate(-90deg)"><circle cx="${r + 8}" cy="${r + 8}" r="${r}" fill="none" stroke="rgba(255,255,255,.08)" stroke-width="5"/><circle class="sv-arcoP" pathLength="1" style="--d:.4s;--t:2s;--p:${prog}" cx="${r + 8}" cy="${r + 8}" r="${r}" fill="none" stroke="${cor}" stroke-width="5" stroke-linecap="round"/></svg>`
}
/* 04/12 (Luiz): OS 8 STORIES de /mockups/stories-v2 — cada um conta uma coisa só, sem foto, um gráfico por story, 6 a 9 s.
   Por pessoa como no Instagram (barras = stories DESSA pessoa). O grupo ganha bolinha própria (Família, com o placar automático do Atlas).
   Os nomes e grupos seguem os desta página: Família (Júlia, Carla, Vó Lúcia, Roberto), Faculdade (Pedro, Rafa, Malu), Trabalho (Diego…), Primos (Gabi…). */
const SV_RK = [['ju', '7h38', '7h54', 100, 'Júlia'], ['eu', '7h42', '7h42', 97, 'Você'], ['vo', '7h31', '7h31', 90, 'Vó Lúcia'], ['ca', '7h12', '7h12', 78, 'Carla'], ['ro', '6h48', '6h48', 64, 'Roberto']]
const svNums = (l, d0 = 2.2) => `<div class="sn">${l.map(([v, u, k], j) => `<div class="sv-up" style="--d:${(d0 + j * .12).toFixed(2)}s"><b>${v}${u ? `<small>${u}</small>` : ''}</b><span>${k}</span></div>`).join('')}</div>`
const S_SONO = { bg: 'noite', dur: 8, h: () => `<div class="sv-corpo">
      <div class="k sv-up" style="--d:.1s">${I('lua', 16)}Noite de domingo</div>
      <div class="big sv-up" style="--d:.25s"><span data-conta="474" data-fmt="h">0h00</span><small>dormidas</small></div>
      <div class="esp"></div><div>${hipno()}</div><div class="esp"></div>
      <p class="t26 sv-up" style="--d:1.9s">Primeira semana inteira sem acordar de madrugada.</p>
      ${svNums([['88', '', 'Nota da noite'], ['0', '', 'Despertares'], ['23h05', '', 'Deitou']])}
      <div class="lg-b sv-up" style="--d:2.6s">BYND</div></div>`, rap: ['Domingo é meu', 'Amanhã eu durmo 8h', 'Boa, Júlia!'] }
const S_PLACAR = { bg: 'grafite', dur: 9, h: () => `<div class="sv-corpo">
      <div class="k sv-up" style="--d:.1s">${I('trofeu', 16)}Disputa de sono · faltam 3 dias</div>
      <div class="sv-tit-troca"><p class="t26 sv-tr1">Como ficou a noite</p><p class="t26 sv-tr2">Júlia assumiu a liderança</p></div>
      <div class="sv-rk"><div class="sv-rk-pos">${[1, 2, 3, 4, 5].map((n) => `<span>${n}</span>`).join('')}</div>
       ${SV_RK.map(([id, a, b, p, n], i) => `<div class="sv-rk-l ${id}" style="top:${i * 54}px">${av(id, 32)}<span class="nm">${n}</span><span class="br"><i style="--d:${(.3 + i * .1).toFixed(1)}s;width:${p}%"></i></span><span class="vl">${a === b ? `<span>${a}</span>` : `<span class="sv-tr1">${a}</span><span class="sv-tr2">${b}</span>`}</span></div>`).join('')}</div>
      <div class="esp"></div>
      <p class="t13 sv-up" style="--d:4.6s;color:var(--tx72)">Júlia dormiu 8h02 e subiu a média para 7h54. Você está 12 min atrás. Ganha quem tiver a maior média até domingo.</p>
      <div class="lg-b sv-up" style="--d:4.8s">BYND</div></div>`, rap: ['Domingo eu viro', 'Boa, Júlia!', 'Hoje eu durmo cedo'] }
const S_DUELO = { bg: 'grafite', dur: 9, h: () => { const eu = [462, 460, 463, 461, 462, 462, 462], ju = [440, 445, 450, 455, 459, 468, 474], lo = 432, hi = 480, W = 342, H = 190
      const X = (i) => 10 + i * (W - 60) / 6, Y = (v) => 10 + (1 - (v - lo) / (hi - lo)) * (H - 20)
      const pe_ = eu.map((v, i) => [X(i), Y(v)]), pj = ju.map((v, i) => [X(i), Y(v)])
      const f = (eu[4] - ju[4]) / ((ju[5] - ju[4]) - (eu[5] - eu[4])), cx = X(4) + f * (X(5) - X(4)), cy = Y(ju[4] + f * (ju[5] - ju[4]))
      const g = [440, 460, 480].map((v) => `<line x1="0" x2="${W}" y1="${Y(v)}" y2="${Y(v)}" stroke="rgba(255,255,255,.06)"/>`).join('')
      const dias = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'].map((d, i) => `<text x="${X(i)}" y="${H + 20}" text-anchor="middle" font-size="11" font-family="Urbanist" fill="rgba(244,245,247,.45)">${d}</text>`).join('')
      return `<div class="sv-corpo">
      <div class="k sv-up" style="--d:.1s">${I('lua', 16)}Duelo da semana · média de sono</div>
      <div class="big sv-up" style="--d:.25s"><span data-conta="12">0</span><small>min na sua frente</small></div>
      <div class="esp"></div>
      <div style="position:relative"><svg class="g borda" width="${W}" height="${H + 26}" viewBox="0 0 ${W} ${H + 26}">${g}${dias}
        <path class="sv-desenha" pathLength="1" style="--d:.6s;--t:1.8s" d="${suave(pe_)}" fill="none" stroke="rgba(244,245,247,.6)" stroke-width="2" stroke-linecap="round"/>
        <path class="sv-desenha" pathLength="1" style="--d:.8s;--t:1.8s" d="${suave(pj)}" fill="none" stroke="#FF6900" stroke-width="2.5" stroke-linecap="round"/>
        <line class="sv-fd" style="--d:2.1s" x1="${cx}" x2="${cx}" y1="${cy + 8}" y2="${H}" stroke="rgba(255,105,0,.5)" stroke-dasharray="2 4"/>
        <circle class="sv-fd" style="--d:2.4s" cx="${pj[6][0]}" cy="${pj[6][1]}" r="4" fill="#FF6900"/><circle class="sv-fd" style="--d:2.3s" cx="${pe_[6][0]}" cy="${pe_[6][1]}" r="3.5" fill="rgba(244,245,247,.8)"/>
      </svg>
      <span class="sv-pulsa" style="--d:2s;position:absolute;left:${cx - 6}px;top:${cy - 6}px;width:12px;height:12px;border-radius:50%;background:#fff;box-shadow:0 0 0 4px rgba(255,105,0,.3)"></span>
      <span class="sv-fd" style="--d:2.4s;position:absolute;left:${pj[6][0] + 10}px;top:${pj[6][1] - 9}px;font:500 13px Urbanist;color:var(--laranja)">Júlia</span>
      <span class="sv-fd" style="--d:2.3s;position:absolute;left:${pe_[6][0] + 10}px;top:${pe_[6][1] - 2}px;font:400 13px Urbanist;color:var(--tx72)">Você</span></div>
      <div class="esp"></div>
      <p class="t26 sv-up" style="--d:2.7s">Sábado eu passei você. Domingo tem mais.</p>
      <button class="sv-fig sv-up" style="--d:3.3s;margin-top:18px" data-sv-reage="Revanche">${I('bandeira')}Revanche<small>7 dias · só nós duas</small></button></div>` }, rap: ['Domingo é meu', 'Aceito a revanche', 'Boa, Júlia!'] }
const S_CONQ = { bg: 'verde', dur: 8, h: () => `<div class="sv-corpo" style="align-items:center;text-align:center">
      <div class="k sv-up" style="--d:.1s;justify-content:center">${I('pes', 16)}10 mil passos por dia</div>
      <div class="sv-anelbox sv-up" style="--d:.2s;margin-top:22px">${anelSvg(1, '#8fd6ab')}<div class="meio"><span class="n" data-conta="21">0</span><small>de 21 dias</small></div></div>
      <div class="sv-dots">${Array.from({ length: 21 }, (_, k) => `<i style="--d:${(.5 + k * .1).toFixed(2)}s"></i>`).join('')}</div>
      <div class="esp"></div>
      <span class="sv-selo sv-up" style="--d:2.7s">${I('ok')}Desafio concluído</span>
      <p class="t26 sv-up" style="--d:2.9s;margin-top:12px">A primeira do grupo a terminar.</p>
      <div style="width:100%;text-align:left">${svNums([['12.380', '', 'Média por dia'], ['18.204', '', 'Melhor dia'], ['21', 'de 21', 'Dias na meta']], 3.1)}</div></div>`, rap: ['Parabéns, Malu!', 'Que constância', 'Próxima eu vou junto'] }
const S_CORRE = { bg: 'brasa', dur: 8, h: () => `<div class="sv-corpo">
      <div class="k sv-up" style="--d:.1s">${I('anda', 16)}Corrida · 06:20 a 07:02</div>
      <div class="big sv-up" style="--d:.25s"><span data-conta="7.2" data-fmt="dec">0</span><small>km</small></div>
      <div class="esp"></div><div>${fcCurva(342, 200)}</div><div class="esp"></div>
      <p class="t26 sv-up" style="--d:2.2s">Quarta corrida da semana. A mais rápida.</p>
      ${svNums([['42:10', '', 'Duração'], ['5′51″', '/km', 'Ritmo'], ['148', 'bpm', 'FC média']], 2.5)}
      <div class="lg-b sv-up" style="--d:2.8s">BYND</div></div>`, rap: ['Que ritmo!', 'Amanhã eu vou junto', 'Boa, Diego!'] }
const S_PASSOS = { bg: 'ambar', dur: 8, h: () => { const W = 342, H = 190, por = [0,0,0,0,0,0,120,640,820,310,260,540,980,420,300,380,760,1240,2100,1380,700,980,210,0], acc = []
      por.reduce((a, v) => (acc.push(a + v), a + v), 0)
      const mx = 13000, X = (i) => i / 23 * W, Y = (v) => 6 + (1 - v / mx) * (H - 12)
      const bmx = Math.max(...por), brs = por.map((v, i) => v ? `<rect class="sv-by" style="--d:${(.4 + i * .05).toFixed(2)}s" x="${X(i) - 3}" y="${H - v / bmx * 40}" width="6" height="${v / bmx * 40}" rx="3" fill="rgba(244,245,247,.18)"/>` : '').join('')
      const p = acc.map((v, i) => [X(i), Y(v)]), d = suave(p)
      const ci = acc.findIndex((v) => v >= 10000), f = (10000 - acc[ci - 1]) / (acc[ci] - acc[ci - 1]), cx = X(ci - 1) + f * (X(ci) - X(ci - 1)), cy = Y(10000)
      return `<div class="sv-corpo">
      <div class="k sv-up" style="--d:.1s">${I('pes', 16)}Passos de hoje</div>
      <div class="big sv-up" style="--d:.25s"><span data-conta="12140">0</span><small>passos</small></div>
      <div class="esp"></div>
      <div style="position:relative"><svg class="g borda" width="${W}" height="${H + 22}" viewBox="0 0 ${W} ${H + 22}"><defs><linearGradient id="aPs" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f1d98c" stop-opacity=".22"/><stop offset="1" stop-color="#f1d98c" stop-opacity="0"/></linearGradient></defs>
        ${brs}<line x1="0" x2="${W}" y1="${cy}" y2="${cy}" stroke="rgba(244,245,247,.3)" stroke-dasharray="3 5"/><text x="22" y="${cy - 7}" font-size="11" font-family="Urbanist" fill="rgba(244,245,247,.5)">meta · 10 mil</text>
        <path class="sv-fd" style="--d:1.8s" d="${d} L${W},${H} L0,${H}Z" fill="url(#aPs)"/>
        <path class="sv-desenha" pathLength="1" style="--d:.5s;--t:2s" d="${d}" fill="none" stroke="#f1d98c" stroke-width="2.5" stroke-linecap="round"/>
        ${['00h', '06h', '12h', '18h', '23h'].map((t, k) => `<text x="${[30, X(6), X(12), X(18), W - 30][k]}" y="${H + 18}" text-anchor="middle" font-size="11" font-family="Urbanist" fill="rgba(244,245,247,.4)">${t}</text>`).join('')}</svg>
      <span class="sv-pulsa" style="--d:2s;position:absolute;left:${cx - 6}px;top:${cy - 6}px;width:12px;height:12px;border-radius:50%;background:#8fd6ab;box-shadow:0 0 0 4px rgba(143,214,171,.25)"></span>
      <span class="sv-fd" style="--d:2.2s;position:absolute;left:${cx - 60}px;top:${cy - 32}px;font:500 13px Urbanist;color:var(--verde)">meta às 17h40</span></div>
      <div class="esp"></div>
      <p class="t26 sv-up" style="--d:2.3s">Fui a pé até o trabalho. Valeu cada passo.</p>
      ${svNums([['9,1', 'km', 'Distância'], ['1h52', '', 'Andando'], ['14', '', 'Andares']], 2.5)}</div>` }, rap: ['Boa, Gabi!', 'Amanhã eu vou a pé também', 'Que dia'] }
const S_SEQ = { bg: 'grafite', dur: 8, h: () => `<div class="sv-corpo">
      <div class="k sv-up" style="--d:.1s">${I('raio', 16)}Sequência de treinos</div>
      <div class="big sv-up" style="--d:.25s"><span data-conta="4">0</span><small>dias seguidos</small></div>
      <div class="sv-semana">
       ${[1, 2, 3].map((k) => `<i class="sv-liga" style="--d:${(.6 + k * .4).toFixed(2)}s;left:${38 + (k - 1) * 50.67}px;width:${50.67 - 38}px"></i>`).join('')}
       ${['S', 'T', 'Q', 'Q', 'S', 'S', 'D'].map((d, k) => `<div class="sv-dia ${k < 4 ? 'f' : ''} ${k === 4 ? 'am' : ''}" style="--d:${(.5 + k * .4).toFixed(2)}s"><span class="c">${k < 4 ? I('ok') : ''}</span>${d}</div>`).join('')}
      </div>
      <p class="t13 sv-up" style="--d:2.2s;margin-top:14px;color:var(--tx55)">Sexta é o quinto. Ninguém do grupo chegou a 5 este mês.</p>
      <div class="esp"></div>
      <p class="t26 sv-up" style="--d:2.5s">Amanhã 6h, academia do campus. Quem vem?</p>
      <button class="sv-fig sv-up" style="--d:3s;margin-top:18px" data-sv-reage="Eu vou">${I('haltere')}Eu vou<small>2 já confirmaram</small></button>
      <div class="sv-mini sv-up" style="--d:3.3s"><span class="avs">${av('pe', 26)}${av('ra', 26)}${av('ma', 26)}</span><span>Na semana: Pedro 4 · você 4 · Rafa 3</span></div></div>`, rap: ['Tô dentro', 'Amanhã não dá', 'Boa, Pedro!'] }
const S_RECUP = { bg: 'verde', dur: 8, h: () => `<div class="sv-corpo" style="align-items:center;text-align:center">
      <div class="k sv-up" style="--d:.1s;justify-content:center">${I('cora', 16)}Recuperação de hoje</div>
      <div class="sv-anelbox sv-up" style="--d:.2s;margin-top:26px">${anelSvg(.86, '#8fd6ab')}<div class="meio"><span class="n" data-conta="86">0</span><small>de 100</small></div></div>
      <span class="sv-selo sv-up" style="--d:2.2s;margin-top:22px">Pronta para treinar</span>
      <div class="esp"></div>
      <p class="t26 sv-up" style="--d:2.5s">Cinco noites sem álcool. A melhor recuperação do mês.</p>
      <div style="width:100%;text-align:left">${svNums([['59', 'ms', 'VFC'], ['52', 'bpm', 'FC em repouso'], ['7h31', '', 'Sono']], 2.7)}</div></div>`, rap: ['Que recuperação!', 'Boa, Carla!', 'Me ensina'] }
/* a fila: Família (grupo, placar automático do Atlas) · Júlia (2) · Pedro · Carla · Diego · Gabi · Malu = 8 stories */
const STORY_PESSOAS = [
  { id: 'fam', grupo: 'fam', nome: 'Família', sub: 'Placar da noite · 06:30', conv: 'fam', quem: 'no grupo', stories: [S_PLACAR] },
  { id: 'ju', sub: 'Família · há 2 h', conv: 'fam', quem: 'a Júlia', stories: [S_SONO, { ...S_DUELO, sub: 'Família · há 40 min' }] },
  { id: 'pe', sub: 'Amigos da faculdade · ontem', conv: 'fac', quem: 'o Pedro', stories: [S_SEQ] },
  { id: 'ca', sub: 'Família · 07:30', conv: 'fam', quem: 'a Carla', stories: [S_RECUP] },
  { id: 'di', sub: 'Turma do trabalho · 07:10', conv: 'trab', quem: 'o Diego', stories: [S_CORRE] },
  { id: 'ga', sub: 'Primos · 21:40', conv: 'pri', quem: 'a Gabi', stories: [S_PASSOS] },
  { id: 'ma', sub: 'Amigos da faculdade · ontem', conv: 'fac', quem: 'a Malu', stories: [S_CONQ] }]
const nomeSt = (p) => p.nome || nm(p.id)
const fotoSt = (p) => p.grupo ? gf(p.grupo, 120) : P[p.id][1]
/* vistos (o anel em gomos, 1 por story, como o status do WhatsApp: o que você já viu fica cinza) */
const VISTOS = 'bynd-stories-vistos'
const leVistos = () => { try { return JSON.parse(localStorage.getItem(VISTOS)) || {} } catch (e) { return {} } }
const marcaVisto = (pi, si) => { const V = leVistos(), k = STORY_PESSOAS[pi].id + ':' + si; if (V[k]) return; V[k] = 1; try { localStorage.setItem(VISTOS, JSON.stringify(V)) } catch (e) {} }
const nVistos = (p) => { const V = leVistos(); return p.stories.filter((_, k) => V[p.id + ':' + k]).length }
const arcoSt = (n, vistos, cor = 'var(--laranja)') => { const C = 2 * Math.PI * 33, gap = n > 1 ? 4.5 : 0, g = C / n - gap
  return `<svg class="ar" viewBox="0 0 70 70" aria-hidden="true">${Array.from({ length: n }, (_, k) => `<circle cx="35" cy="35" r="33" fill="none" stroke="${k < vistos ? 'rgba(255,255,255,.2)' : cor}" stroke-width="2" stroke-dasharray="${g.toFixed(2)} ${(C - g).toFixed(2)}" stroke-dashoffset="${(-k * (g + gap)).toFixed(2)}" stroke-linecap="round"/>`).join('')}</svg>` }
const MEU = 'bynd-meu-story'
const postouHoje = () => { try { return localStorage.getItem(MEU) === isoHoje() } catch (e) { return false } }
function pintaFila() { const f = $('.st-fila'); if (!f) return
  const ord = STORY_PESSOAS.map((p, k) => [p, k]).sort((a, b) => (nVistos(a[0]) >= a[0].stories.length) - (nVistos(b[0]) >= b[0].stories.length))
  f.innerHTML = `<div class="st eu" data-cheia="camera"><div class="st-a sg">${postouHoje() ? arcoSt(1, 0) : ''}<span style="background-image:url(${P.eu[1]})"></span><i class="mais">${I('mais')}</i></div><span class="st-n">Seu story</span></div>
  ${ord.map(([p, k]) => { const n = p.stories.length, v = nVistos(p), tudo = v >= n
    return `<div class="st" data-story="${k}"><div class="st-a sg">${arcoSt(n, v)}<span style="background-image:url(${fotoSt(p)})"></span>${p.grupo ? `<i class="mais grp">${I('trofeu')}</i>` : ''}</div><span class="st-n ${tudo ? 'visto' : ''}">${nomeSt(p)}</span></div>` }).join('')}` }
pintaFila()
// player
const PL = { pi: 0, si: 0, el: 0, pausa: false, anda: false, ult: 0, atual: null, raf: 0 }
const ver = $('#ver'), durAtual = () => (STORY_PESSOAS[PL.pi]?.stories[PL.si]?.dur || 8) * 1000
let bars = []
function montaPlayer() {
  ver.innerHTML = `<div class="sv-palco" id="palco"></div><div class="sv-prog" id="svProg"></div>
   <button class="vb sv-x" data-fecha-cheia aria-label="Fechar">${I('x', 22)}</button>
   <div class="sv-veu" id="svVeu"></div>
   <div class="sv-trilho" id="svTrilho">${[['cora', 'Força'], ['raio', 'Bora'], ['trofeu', 'Respeito'], ['mic', 'Áudio'], ['bandeira', 'Revanche']].map(([ic, t]) => `<button data-sv-reage="${t}">${I(ic, 22)}<span>${t}</span></button>`).join('')}</div>
   <div class="sv-rap" id="svRap"></div>
   <div class="sv-pe"><button class="campo" data-sv-resp>Responder</button><button class="forca" data-sv-forca aria-label="Dar força">${I('cora', 24)}</button></div><div class="sv-toque" id="svToque"></div>`
}
montaPlayer()
const palco = $('#palco')
function atualizaBarras() { const p = STORY_PESSOAS[PL.pi]; $('#svProg').innerHTML = p.stories.map(() => '<i><b></b></i>').join(''); bars = $$('#svProg b') }
function mostraStory(dir) {
  const p = STORY_PESSOAS[PL.pi], s = p.stories[PL.si]
  const d = document.createElement('div'); d.className = 'sv-sl entra bg-' + s.bg + (dir < 0 ? ' volta' : ''); d.style.setProperty('--dur', s.dur + 's')
  const ava = p.grupo ? `<span class="av atl" style="width:34px;height:34px">${SIMB}</span>` : av(p.id, 34)
  d.innerHTML = s.h() + `<div class="sv-sh">${ava}<span><b>${nomeSt(p)}</b><small>${s.sub || p.sub}</small></span></div>`
  palco.append(d); if (PL.atual) { const v = PL.atual; v.classList.add('sai'); if (dir < 0) v.classList.add('volta'); setTimeout(() => v.remove(), 460) } PL.atual = d
  requestAnimationFrame(() => requestAnimationFrame(() => { d.classList.remove('entra', 'volta'); d.classList.add('on'); conta(d) }))
  const f = $('.sv-pe .forca', ver); if (f) f.classList.remove('on'); $('.sv-pe .campo', ver).textContent = 'Responder ' + p.quem
  marcaVisto(PL.pi, PL.si)
}
function proximo() { const p = STORY_PESSOAS[PL.pi]
  if (PL.si + 1 < p.stories.length) { PL.si++; PL.el = 0; mostraStory(1) }
  else if (PL.pi + 1 < STORY_PESSOAS.length) { PL.pi++; PL.si = 0; PL.el = 0; atualizaBarras(); mostraStory(1) }
  else { fechaCheia(ver) } }
function anterior() { if (PL.el > 800) { PL.el = 0; return }
  if (PL.si > 0) { PL.si--; PL.el = 0; mostraStory(-1) }
  else if (PL.pi > 0) { PL.pi--; PL.si = STORY_PESSOAS[PL.pi].stories.length - 1; PL.el = 0; atualizaBarras(); mostraStory(-1) }
  else { PL.el = 0 } }
const laco = (t) => { if (!PL.anda) return; const dt = Math.min(64, t - PL.ult), D = durAtual(); PL.ult = t; if (!PL.pausa && !PL.reagindo) PL.el += dt; if (PL.el >= D) { PL.el = 0; proximo() }
  bars.forEach((b, k) => b.style.width = (k < PL.si ? 100 : k === PL.si ? Math.min(100, PL.el / durAtual() * 100) : 0) + '%'); PL.raf = requestAnimationFrame(laco) }
function abreStories(pessoaIdx) { palco.innerHTML = ''; PL.atual = null; PL.pi = pessoaIdx; PL.si = 0; PL.el = 0; PL.pausa = false; ver.classList.remove('pausa')
  const p = STORY_PESSOAS[pessoaIdx], v = nVistos(p); if (v > 0 && v < p.stories.length) PL.si = v   // continua de onde parou (como no Instagram)
  fechaReacao(); atualizaBarras(); mostraStory(1); PL.anda = true; PL.ult = performance.now(); cancelAnimationFrame(PL.raf); PL.raf = requestAnimationFrame(laco) }
function paraStories() { PL.anda = false; cancelAnimationFrame(PL.raf); fechaReacao(); pintaFila() }
/* REAGIR (mockup "Reagir e responder"): toque no coração = Força · segurar = Bora, Respeito, Áudio e Revanche ·
   Responder = respostas rápidas. Toda reação cai na conversa do grupo (sem tela nova). */
const avisoSv = (t) => { $$('.sv-aviso', ver).forEach((x) => x.remove()); const a = document.createElement('div'); a.className = 'sv-aviso'; a.innerHTML = `${I('ok')}<span></span>`; $('span', a).textContent = t; ver.append(a); requestAnimationFrame(() => a.classList.add('on')); setTimeout(() => { a.classList.remove('on'); setTimeout(() => a.remove(), 300) }, 1900) }
const naConversa = (g, t) => { try { const CH = 'bynd-chat-' + g, L = JSON.parse(localStorage.getItem(CH)) || []; L.push({ t, h: new Date().toTimeString().slice(0, 5), em: Date.now() }); localStorage.setItem(CH, JSON.stringify(L.slice(-200))) } catch (e) {} }
function fechaReacao() { PL.reagindo = false; ver.classList.remove('reagindo'); $('#svTrilho')?.classList.remove('on'); $('#svRap')?.classList.remove('on') }
function abreTrilho() { PL.reagindo = true; ver.classList.add('reagindo'); $('#svTrilho').classList.add('on') }
function abreRapidas() { const p = STORY_PESSOAS[PL.pi], s = p.stories[PL.si]
  $('#svRap').innerHTML = `<div class="k">Respostas rápidas</div><div class="chips">${(s.rap || ['Boa!', 'Que dia', 'Bora junto']).map((t) => `<button class="chip" data-sv-rap>${t}</button>`).join('')}
   <button class="chip lj" data-sv-reage="Áudio">${I('mic', 16)}Torcida em áudio · 5 s</button><button class="chip lj" data-sv-reage="Revanche">${I('bandeira', 16)}Revanche · 7 dias</button></div>`
  PL.reagindo = true; ver.classList.add('reagindo'); $('#svRap').classList.add('on') }
function reage(t, origem) { const p = STORY_PESSOAS[PL.pi], G = GR[p.conv]
  if (origem) { const r = origem.getBoundingClientRect(), voa = document.createElement('span'); voa.className = 'sv-voa'; voa.innerHTML = origem.querySelector('svg')?.outerHTML || ''; voa.style.left = (r.left + r.width / 2 - 14) + 'px'; voa.style.top = (r.top + 8) + 'px'; ver.append(voa)
    requestAnimationFrame(() => requestAnimationFrame(() => voa.classList.add('vai'))); setTimeout(() => voa.remove(), 700) }
  fechaReacao()
  const txt = t === 'Áudio' ? 'Torcida em áudio · 5 s' : t === 'Revanche' ? 'Revanche · 7 dias' : t
  naConversa(p.conv, `${txt} · no story ${p.grupo ? 'do grupo' : (p.quem.startsWith('o ') ? 'do ' : 'da ') + nomeSt(p)}`)
  avisoSv(t === 'Áudio' ? 'Torcida em áudio enviada' : t === 'Revanche' ? `Revanche enviada ${p.grupo ? 'para o grupo' : 'para ' + p.quem}` : t === 'Eu vou' ? `Você confirmou na conversa ${G ? 'da ' + curto(G.n) : ''}` : `${t} enviado ${p.grupo ? 'para o grupo' : 'para ' + p.quem}`) }
function responde(t) { const p = STORY_PESSOAS[PL.pi], G = GR[p.conv]; fechaReacao()
  const b = document.createElement('div'); b.className = 'sv-bal'; b.textContent = t.replace(/[.!]?$/, (m) => m || '.'); ver.append(b); requestAnimationFrame(() => b.classList.add('on')); setTimeout(() => { b.classList.add('sai'); setTimeout(() => b.remove(), 600) }, 1300)
  naConversa(p.conv, b.textContent); setTimeout(() => avisoSv(`Enviado na conversa ${G ? 'da ' + curto(G.n) : 'do grupo'}`), 500) }
// o coração: toque = Força; segurar = o trilho das reações
{ let tm = null, segurou = false
  ver.addEventListener('pointerdown', (e) => { if (!e.target.closest('[data-sv-forca]')) return; segurou = false; tm = setTimeout(() => { segurou = true; abreTrilho(); navigator.vibrate?.(8) }, 380) })
  ver.addEventListener('pointerup', (e) => { if (!e.target.closest('[data-sv-forca]')) return; clearTimeout(tm) })
  ver.addEventListener('click', (e) => { const t = e.target, q = (s) => t.closest(s); let x
    if ((x = q('[data-sv-forca]'))) { e.stopPropagation(); if (segurou) { segurou = false; return } const on = !x.classList.contains('on'); x.classList.toggle('on', on); if (on) { const p = STORY_PESSOAS[PL.pi]; naConversa(p.conv, `Força · no story ${p.grupo ? 'do grupo' : (p.quem.startsWith('o ') ? 'do ' : 'da ') + nomeSt(p)}`); avisoSv(`Força enviada ${p.grupo ? 'para o grupo' : 'para ' + p.quem}`) } return }
    if ((x = q('[data-sv-reage]'))) { e.stopPropagation(); reage(x.dataset.svReage, x); return }
    if ((x = q('[data-sv-rap]'))) { e.stopPropagation(); responde(x.textContent); return }
    if ((x = q('[data-sv-resp]'))) { e.stopPropagation(); ver.classList.contains('reagindo') ? fechaReacao() : abreRapidas(); return }
    if (q('#svVeu')) { e.stopPropagation(); fechaReacao() } }, true) }
/* CRIAR (mockup "Como o story é criado"): a pulseira percebe a noite boa, o app avisa e já monta 3 modelos; você escolhe o grupo e posta */
const hipMini = (h, gap) => `<svg width="148" height="${h}" viewBox="0 0 148 ${h}">${[[0,2,18],[18,3,30],[48,2,20],[68,1,12],[80,2,16],[96,3,22],[118,1,14],[132,2,16]].map(([x, e, w]) => `<rect x="${x}" y="${e * gap + 2}" width="${w}" height="${gap > 20 ? 12 : 9}" rx="${gap > 20 ? 3 : 2.5}" fill="#f4f5f7" fill-opacity=".85"/>`).join('')}</svg>`
const MINI = [
  `<div class="mc bg-noite"><div class="k">${I('lua', 12)}Sua noite</div><div class="bigm num">7h42</div><div style="margin-top:22px">${hipMini(70, 17)}</div><p>Dormi antes da meia-noite a semana toda.</p><div class="lg-m">BYND</div></div>`,
  `<div class="mc bg-grafite"><div class="k">${I('lua', 12)}Duelo com a Lari</div><div class="bigm num">+37<small>min</small></div><svg width="148" height="80" viewBox="0 0 148 80" style="margin-top:18px"><path d="M0,60 C30,55 50,48 74,40 S120,22 148,14" fill="none" stroke="#FF6900" stroke-width="2"/><path d="M0,30 C30,32 60,36 90,38 S130,40 148,40" fill="none" stroke="rgba(244,245,247,.55)" stroke-width="1.6"/></svg><p>Passei a Lari na média da semana.</p><div class="lg-m">BYND</div></div>`,
  `<div class="mc bg-noite"><div class="k">${I('lua', 12)}Sua noite</div><div style="margin-top:40px">${hipMini(110, 27)}</div><p style="margin-top:28px">Sem números, só o desenho da noite.</p><div class="lg-m">BYND</div></div>`]
const GRP_CRIA = [['fam', 'Família', true], ['pri', 'Primos', false], ['fac', 'Faculdade', false]]
function folhaCriar() {
  abreFolha('Novo story · hoje', `<div class="cr-car" id="crCar">${MINI.map((m) => `<div class="cr-sl">${m}</div>`).join('')}</div>
   <div class="cr-pts">${MINI.map((_, k) => `<i class="${k ? '' : 'on'}"></i>`).join('')}</div>
   <p class="rot">Mandar para</p>
   <div class="cr-gch">${GRP_CRIA.map(([g, n, on]) => `<button class="cr-gc ${on ? 'on' : ''}" data-cr-g="${g}"><span class="av" style="width:28px;height:28px;background-image:url(${gf(g, 84)})"></span>${n}</button>`).join('')}</div>
   <button class="tg cr-tg" data-cr-tg><span>Esconder os números<small>mostra só o desenho do gráfico</small></span><i></i></button>`,
  '<button class="bt cr-bt" data-cr-posta>Postar · some em 24 horas</button>')
  const car = $('#crCar'); let tmc; car.addEventListener('scroll', () => { clearTimeout(tmc); tmc = setTimeout(() => { const k = Math.round(car.scrollLeft / 196); $$('.cr-pts i').forEach((p, j) => p.classList.toggle('on', j === k)) }, 60) }, { passive: true })
}
document.addEventListener('click', (e) => { const t = e.target, q = (s) => t.closest(s); let x
  if ((x = q('[data-cr-g]'))) { e.stopPropagation(); x.classList.toggle('on'); const n = $$('.cr-gc.on').length, b = $('[data-cr-posta]'); if (b) { b.disabled = !n; b.style.opacity = n ? 1 : .5 } return }
  if ((x = q('[data-cr-tg]'))) { e.stopPropagation(); x.classList.toggle('on'); $('#crCar')?.classList.toggle('sem-num', x.classList.contains('on')); return }
  if ((x = q('[data-cr-posta]'))) { e.stopPropagation(); const gs = $$('.cr-gc.on').map((b) => b.textContent.trim()); if (!gs.length) return
    try { localStorage.setItem(MEU, isoHoje()) } catch (er) {} fechaFolha(); $('#crBan')?.classList.remove('on')
    setTimeout(() => { pintaFila(); const a = $('.st.eu .ar'); a?.classList.add('enche'); toast(`Postado para ${gs.length > 1 ? gs.slice(0, -1).join(', ') + ' e ' + gs.at(-1) : gs[0]}`) }, 350); return }
  if ((x = q('#crBan'))) { e.stopPropagation(); x.classList.remove('on'); folhaCriar(); return }
}, true)
// o aviso do app: a noite boa já virou story (aparece uma vez por dia, enquanto você não postou)
{ const b = document.createElement('div'); b.className = 'cr-ban'; b.id = 'crBan'; b.setAttribute('role', 'button')
  b.innerHTML = `<span class="ic">${I('lua', 20)}</span><span><b>Sua noite está pronta para o story</b><small>7h42 · você passou a Lari no grupo Primos</small></span>`
  document.body.append(b)
  const BAN = 'bynd-story-aviso'; let ja = false; try { ja = localStorage.getItem(BAN) === isoHoje() } catch (e) {}
  window.mostraAvisoStory = () => { b.classList.add('on'); clearTimeout(b._t); b._t = setTimeout(() => b.classList.remove('on'), 7000) }
  if (!ja && !postouHoje() && !/abre=/.test(location.search)) setTimeout(() => { if (algoAberto()) return; window.mostraAvisoStory(); try { localStorage.setItem(BAN, isoHoje()) } catch (e) {} }, 1600) }
// toque: metade direita = próximo, metade esquerda = anterior, segurar = pausa
{ const tq = $('#svToque'); let tm = null, segurou = false, dy0 = null, dyAcc = 0
  tq.addEventListener('pointerdown', (e) => { segurou = false; dy0 = e.clientY; dyAcc = 0; tm = setTimeout(() => { segurou = true; PL.pausa = true; ver.classList.add('pausa') }, 180) })
  const solta = (e) => { clearTimeout(tm)
    if (dyAcc > 100) { fechaCheia(ver); ver.style.transform = ''; ver.classList.remove('arrastando'); dy0 = null; return }
    ver.style.transform = ''; ver.classList.remove('arrastando'); dy0 = null
    if (segurou) { segurou = false; PL.pausa = false; ver.classList.remove('pausa'); return }
    if (e.type !== 'pointerup') return; e.clientX < innerWidth * .5 ? anterior() : proximo() }
  tq.addEventListener('pointermove', (e) => { if (dy0 === null) return; dyAcc = Math.max(0, e.clientY - dy0); if (dyAcc > 10) { clearTimeout(tm); ver.classList.add('arrastando'); ver.style.transform = `translateY(${dyAcc * .6}px) scale(${1 - dyAcc * .0005})`; ver.style.opacity = Math.max(.3, 1 - dyAcc / 400) } })
  tq.addEventListener('pointerup', solta); tq.addEventListener('pointercancel', solta); tq.addEventListener('pointerleave', (e) => { if (segurou) solta(e) }) }

/* ---------- NAVEGACAO ---------- */
const raiz = $('#raiz'), rRaiz = $('#rRaiz'), topo = $('#topo')
const algoAberto = () => $$('.sub.on, .cheia.on, .fl.on').length > 0
const sincDock = () => dock(!algoAberto())
function trocaAba(p) {
  $$('.seg-p [data-aba]').forEach((b) => b.classList.toggle('on', b.dataset.aba === p))
  $$('[data-pane]').forEach((x) => { x.hidden = x.dataset.pane !== p })
  rRaiz.scrollTop = 0; rolouRaiz.rec = false; rolou()
}
function acorda(el) { if (el.style.display === 'none') { el.style.display = ''; void el.offsetWidth } }
function dorme(el, ms) { setTimeout(() => { if (!el.classList.contains('on')) el.style.display = 'none' }, ms) }
function religaRola(el) { const r = el.querySelector('.rola'); if (!r) return; const y = r.scrollTop; r.style.overflowY = 'hidden'; requestAnimationFrame(() => { r.style.overflowY = ''; r.scrollTop = y }) }
function abreSub(el) { acorda(el); el.querySelector('.rola') && (el.querySelector('.rola').scrollTop = 0); el.addEventListener('transitionend', function f(e) { if (e.target !== el) return; el.removeEventListener('transitionend', f); religaRola(el) }); setTimeout(() => religaRola(el), 520); el.classList.add('on'); el.setAttribute('aria-hidden', 'false'); raiz.classList.add('atras'); sincDock() }
function fechaSub(el) { if (el.id === 'conv') calaAtlas(); el.classList.add('indo'); el.classList.remove('on'); el.setAttribute('aria-hidden', 'true'); raiz.classList.remove('atras'); sincDock(); setTimeout(() => el.classList.remove('indo'), 440); dorme(el, 480) }
function abreConversa(g) { calaAtlas(); const c = $('#conv'); c.innerHTML = conversa(g); abreSub(c); const r = $('.rola', c); r.scrollTop = r.scrollHeight; requestAnimationFrame(() => { r.scrollTop = r.scrollHeight }); ligaConversa(c, g)
  let mexeu = false; const fixa = () => { if (!mexeu) r.scrollTop = r.scrollHeight }
  r.addEventListener('touchstart', () => { mexeu = true }, { once: true, passive: true }); r.addEventListener('wheel', () => { mexeu = true }, { once: true, passive: true }); r.addEventListener('pointerdown', () => { mexeu = true }, { once: true, passive: true })
  $$('img', c).forEach((im) => im.addEventListener('load', fixa, { once: true })) }
function abreCheia(id) { const el = $('#' + id); if (id === 'novo') montaNovo(); acorda(el); el.classList.add('on'); el.setAttribute('aria-hidden', 'false'); if (id === 'ver') abreStories(+el.dataset.k || 0); sincDock() }
function fechaCheia(el) { el.classList.remove('on'); el.style.transform = ''; el.style.opacity = ''; dorme(el, 480); el.setAttribute('aria-hidden', 'true'); if (el === ver) paraStories(); sincDock() }
const fechaTodasCheias = () => $$('.cheia.on').forEach(fechaCheia)
function fechaMenu(m) { m.classList.add('sai'); setTimeout(() => m.classList.remove('on', 'sai'), 200) }

// abas que somem
$('#pb').innerHTML = [3, 9, 18].map((b, k) => { const n = 3, st = 100 / (n + 1), a = (k + 1) * st, c = (k + 2) * st
  const m = k === n - 1 ? `linear-gradient(to top,transparent ${k * st}%,#000 ${a}%)` : `linear-gradient(to top,transparent ${k * st}%,#000 ${a}%,#000 ${c}%,transparent ${c + st}%)`
  return `<i style="-webkit-backdrop-filter:blur(${b}px);backdrop-filter:blur(${b}px);-webkit-mask:${m};mask:${m}"></i>` }).join('') + '<b></b>'
const rolouRaiz = { ult: 0, rec: false, pend: false, rol: -1 }
function rolou() { const y = Math.max(0, rRaiz.scrollTop), dy = y - rolouRaiz.ult
  const r = Math.min(1, y / 70); if (r !== rolouRaiz.rol) { rolouRaiz.rol = r; topo.style.setProperty('--rolou', r.toFixed(3)) }
  if (y < 120) rolouRaiz.rec = false; else if (dy > 6) rolouRaiz.rec = true; else if (dy < -6) rolouRaiz.rec = false
  if (topo.classList.contains('rec') !== rolouRaiz.rec) topo.classList.toggle('rec', rolouRaiz.rec); if (Math.abs(dy) > 6 || y < 120) rolouRaiz.ult = y }
rRaiz.addEventListener('scroll', () => { if (rolouRaiz.pend) return; rolouRaiz.pend = true; requestAnimationFrame(() => { rolouRaiz.pend = false; rolou() }) }, { passive: true })
$$('#convites .rola').forEach((r) => { let p = false; r.addEventListener('scroll', () => { if (p) return; p = true; requestAnimationFrame(() => { p = false; $('.cab', r).classList.toggle('vidro', r.scrollTop > 8) }) }, { passive: true }) })
// pontinhos pilula dos cartoes de grupo
{ const f = $('#gcFila'), pts = $$('.gc-pts i'); let p = false
  f.addEventListener('scroll', () => { if (p) return; p = true; requestAnimationFrame(() => { p = false; const c = f.firstElementChild, k = Math.round(f.scrollLeft / (c.offsetWidth + 6)); pts.forEach((x, j) => x.classList.toggle('on', j === k)) }) }, { passive: true }) }

/* ---------- TOQUES ---------- */
document.addEventListener('click', (e) => {
  const t = e.target, q = (s) => t.closest(s)
  let x
  if ((x = q('[data-fecha-fl]'))) { fechaFolha(); return }
  if ((x = q('.reac [data-copia]'))) { const tx = x.closest('.atl-msg')?.querySelector('p')?.textContent || ''; try { navigator.clipboard?.writeText(tx)?.catch?.(() => {}) } catch (er) { /* sem permissão */ }
    x.innerHTML = i15(IC_OK); clearTimeout(x._t); x._t = setTimeout(() => { x.innerHTML = i15(IC_COP) }, 1400); return }
  if ((x = q('.reac [data-voto]'))) { const r = x.closest('.reac'), k = r.dataset.reac, v = +x.dataset.voto, V = leVotos(), nv = V[k] === v ? 0 : v
    if (nv) V[k] = nv; else delete V[k]; try { localStorage.setItem(VOTOS, JSON.stringify(V)) } catch (er) { /* sem armazenamento */ }
    $$('[data-voto]', r).forEach((b) => b.classList.toggle('on', +b.dataset.voto === nv)); return }
  if ((x = q('[data-part]'))) { e.stopPropagation(); folhaParticipar(x.dataset.part); return }
  if ((x = q('[data-fim]'))) { e.stopPropagation(); folhaResultado(x.dataset.fim); return }
  if ((x = q('[data-placar]'))) { e.stopPropagation(); folhaPlacar(x.dataset.placar); return }
  if ((x = q('[data-entra]'))) { const id = x.dataset.entra, bts = $$(`[data-part="${id}"]`), on = !bts[0]?.classList.contains('dentro'), a = API()
    if (a) { if (on) a.entrar(id, SOBRE[id]?.ini === 'hoje' ? 'hoje' : 'segunda'); else a.sair(id); repintaDz() }   // 04/12: grava no caderno único (aparece em Objetivos na hora)
    else bts.forEach((b) => { b.classList.toggle('dentro', on); b.textContent = on ? 'Participando' : 'Participar' })
    fechaFolha()
    toast(on ? (SOBRE[id].ini === 'hoje' ? 'Pronto. Começa hoje.' : 'Pronto. Começa segunda, você recebe um lembrete.') : 'Você saiu do desafio'); return }
  if ((x = q('[data-revanche]'))) { fechaFolha(); toast(`Revanche enviada para ${x.dataset.revanche}`); return }
  if ((x = q('[data-abre-grupo]'))) { fechaFolha(); setTimeout(() => abreConversa(x.dataset.abreGrupo), 200); return }
  if ((x = q('[data-audio]'))) { const b = x.closest('.bal'); b.classList.toggle('toca'); return }
  if ((x = q('[data-forca]'))) { e.stopPropagation(); x.classList.toggle('on'); return }
  if ((x = q('[data-aba]'))) { trocaAba(x.dataset.aba); return }
  if ((x = q('[data-aba-ir]'))) { trocaAba(x.dataset.abaIr); return }
  if ((x = q('[data-desafio]'))) { ir('desafio', { id: x.dataset.desafio }); return }   // 04/12: a página única do Desafio (a antiga)
  if ((x = q('[data-grupo]'))) { abreConversa(x.dataset.grupo); return }
  if ((x = q('[data-sub]'))) { abreSub($('#' + x.dataset.sub)); return }
  if ((x = q('[data-volta]'))) { fechaSub(x.closest('.sub')); return }
  if ((x = q('[data-cv]'))) { const li = x.closest('.li'), sim = x.dataset.cv === 'sim'; toast(sim ? 'Pronto, você entrou.' : 'Convite recusado'); li.style.transition = 'opacity .3s'; li.style.opacity = '0'; setTimeout(() => li.remove(), 300)
    const em = $('.sino em'); const n = Math.max(0, (+em.textContent || 0) - 1); em.textContent = n; em.style.display = n ? '' : 'none'; return }
  if ((x = q('[data-story]'))) { ver.dataset.k = x.dataset.story; abreCheia('ver'); return }
  if ((x = q('[data-cheia]'))) { abreCheia(x.dataset.cheia); return }
  if ((x = q('[data-volta-cheia]')) || (x = q('[data-fecha-cheia]'))) { fechaCheia(x.closest('.cheia')); return }
  if (q('[data-fecha-tudo]')) { fechaTodasCheias(); return }
  if ((x = q('[data-clipe]'))) { $('#mf').classList.add('on'); return }
  if ((x = q('[data-fecha-mf]'))) { fechaMenu($('#mf')); return }
  if ((x = q('[data-mf]'))) { const a = x.dataset.mf; fechaMenu($('#mf')); if (a === 'galeria') toast('Abriria a galeria de fotos'); else setTimeout(() => abreCheia(a), 120); return }
  if ((x = q('[data-tg]'))) { x.classList.toggle('on'); $('#car').classList.toggle('sem', x.classList.contains('on')); return }
  if ((x = q('[data-g]'))) { x.classList.toggle('on'); const n = $$('#novo .g.on').length, b = $('#novo [data-env]'); b.textContent = n ? `Compartilhar em ${n} ${n > 1 ? 'grupos' : 'grupo'}` : 'Escolha um grupo'; b.style.opacity = n ? 1 : .5; return }
  if ((x = q('[data-env]'))) { const n = $$('#novo .g.on').length; if (!n) return; fechaTodasCheias(); toast(`Story enviado para ${n} ${n > 1 ? 'grupos' : 'grupo'}`); return }
  if ((x = q('[data-toast]'))) { toast(x.dataset.toast); return }
})
addEventListener('keydown', (e) => { if (e.key !== 'Escape') return; if (fl.classList.contains('on')) return fechaFolha(); const c = $$('.cheia.on').pop(); if (c) return fechaCheia(c); if ($('#mf.on')) return fechaMenu($('#mf')); const s = $('.sub.on'); if (s) fechaSub(s) })
rolou()

// começa com tudo que está fechado fora de cena
$$('.fl, .cheia, .sub').forEach((el) => { if (!el.classList.contains('on')) el.style.display = 'none' })

/* ---------- ?abre= para abrir direto cada parte ---------- */
{ const u = new URLSearchParams(location.search), a = u.get('abre')
  if (a) setTimeout(() => {
    if (a === 'grupos') trocaAba('gr')
    else if (a === 'desafios') trocaAba('de')
    else if (a === 'conv-fam') abreConversa('fam')
    else if (a === 'conv-fac') abreConversa('fac')
    else if (a === 'conv-trab') abreConversa('trab')
    else if (a === 'conv-pri') abreConversa('pri')
    else if (/^story-/.test(a)) { const QUEM = { familia: 'fam', julia: 'ju', pedro: 'pe', carla: 'ca', diego: 'di', gabi: 'ga', malu: 'ma', rafa: 'fam' }   // 04/12: os 8 stories (a Rafa não tem mais story: abre o do grupo)
      ver.dataset.k = String(Math.max(0, STORY_PESSOAS.findIndex((p) => p.id === QUEM[a.slice(6)]))); abreCheia('ver') }
    else if (a === 'criar') folhaCriar()
    else if (a === 'aviso-story') window.mostraAvisoStory()
    else if (a === 'participar') folhaParticipar('passos10')
    else if (a === 'resultado') folhaResultado('fim1')
    else if (a === 'placar') folhaPlacar('fam')
    else if (a === 'novo-story') abreCheia('novo')
    else if (a === 'concluidos') trocaAba('de')
    else if (a === 'convites') abreSub($('#convites'))
    else if (a === 'camera') abreCheia('camera')
  }, 100) }
