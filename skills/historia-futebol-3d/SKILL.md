---
name: historia-futebol-3d
description: Faz fotos e Shorts verticais (1080x1920) de história do futebol brasileiro no estilo "bonecos cabeça-redonda em mundo 3D" (cabeça grande cor de pele, tronco largo com uniforme, calção bufante, pernas de palito, mãos de bolinha preta, estádio/campo 3D com fundo desfocado, legenda branca de uma palavra). Use quando o usuário pedir "no estilo do derby", "estilo história do futebol", "use a skill historia-futebol-3d" ou um vídeo/foto de história de clube.
---

# História do futebol 3D

Motor: three.js dentro do Remotion (base: skill cartoon-3d-short). Personagens são desenhos Canvas2D (boneco.ts)
colados em cartões 3D virados para a câmera; o cenário é 3D com contorno (ink), desfoque de lente e grade de cor.

## Regras
- Imitar o ESTILO, nunca o conteúdo: personagens, roteiros, enquadramentos, logo, marca d'água e nome do canal de
  referência são proibidos. Não citar o canal em narração ou descrição. Não postar se passando por ele.
- Escudos reais de clubes: não. Usar só as cores (e um escudo genérico colorido).
- Jogadores reais: apelidos modificados, nunca o nome completo.
- Falas e legendas em português do Brasil.

## Projeto
1. Criar projeto Remotion (remotion 4.0.242, @remotion/three, three 0.169, @react-three/fiber 8.17.10,
   @react-three/postprocessing 2.16.3, postprocessing 6.36.4, react 18.3.1).
2. Copiar `templates/cena/*` para `src/videos/<nome>/` e `templates/Root.tsx` para `src/`.
3. Foto: `COMP=DerbyStill node scripts/bridge-stills.mjs out/<nome>/x_ 0 1` (sem GPU: ~40 s por imagem).
   Na nuvem sem GPU usar `GL=swangle` e o Chromium do Playwright.

## Bonecos (`boneco.ts`, `desenhaBoneco(pen, roupa, opts)`)
- `Roupa`: pele, cabelo (liso, crespo, careca, grisalho, topete, boina, palha), corCabelo, bigode, oculos,
  camisa, listras[], manga, gola (v, polo, redonda, cordao), corGola, escudo (cor), numero, calcao, meiao, chuteira,
  terno {cor, gravata} para técnico/dirigente/torcedor antigo.
- `Opts`: cara (normal, sorriso, dentes, bravo, surpreso, triste, serio, grito), pose (baixo, comemora, dois,
  cintura, aponta), olhar (-1..1), piscar (0..1).
- Medidas (estudo de 60 quadros): cabeça D = 320 px no canvas 600x1000 (≈ 40 % da altura), tronco 0.84-0.88 D
  de largura e 0.66 D de altura (retângulo de cantos arredondados), mangas grossas 0.1 D, calção bufante 0.2 D,
  pernas de palito 0.055 D com meião até ~60 % da perna, mãos bolinha preta r 0.05 D, contorno fino 0.013 D
  quase preto, olhos ovais pretos pequenos com brilho branco a ±0.32 R do centro, sobrancelha grossa curta,
  boca pequena. Cabelo liso com volume acima da cabeça e mechas claras finas.

## Cena (`Still.tsx`)
- Câmera baixa (≈1 m), olhando um pouco para cima, FOV 40, rolagem -2.5°; herói enquadrado da cintura para cima.
- Fundo: torcida em arquibancada/barranco, cerca branca, árvores, céu azul. Desfoque cInf 12-14 no fundo, foco nos olhos.
- Luz do dia: sol az 125 / el 42 relativo à câmera, sombra 4096.
- Pós: ink → lens pre → lens main → bloom → NEUTRAL → grade (MSAA 4).

## Vídeo (pendente)
Seguir o pipeline da skill cartoon-3d-short (roteiro → voz → story.ts → renders). Legendas: uma palavra branca,
fonte arredondada (Nunito Black), contorno preto, centralizada a ~65 % da altura.
Sem GPU um vídeo de 60 s leva ~20 h; rodar num computador com placa de vídeo.
