# Prompt gambar untuk lobby desa

Untuk owner: salin satu kotak ke Gemini, satu kotak satu gambar. Hasilnya masuk `assets/lobby/refs/` (tidak masuk git).

## TAHAP 1: KONSEP BEBAS (mulai dari sini)

Jangan lampirkan denah atau foto game: biarkan Gemini mengarang sendiri. Pilih yang kamu suka, boleh campuran. Simpan sebagai `K1.png` dan seterusnya.

### K1. Empat ide sekaligus

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Show four very different ideas for this place in a 2 by 2 grid, each with its own layout, landmark, colours and time of day. Surprise me. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K2. Kampung angkringan

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: a whole little quarter of angkringan carts and coffee stalls with crooked roofs, narrow lanes, smoke, steam and hundreds of warm bulbs, opening onto a square. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K3. Pasar malam

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: a village night fair with a small hand-cranked ferris wheel, a carousel, game stalls and a cinema screen, very colourful and noisy. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K4. Beringin raksasa

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: everything happens around and inside one gigantic banyan tree, with wooden decks, stairs, hanging lanterns, swings and a coffee stall between its roots. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K5. Kampung di atas air

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: a floating hangout on a big fish pond, with thatched huts, bamboo bridges, boats that sell coffee, and a cinema screen standing in the water. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K6. Warkop raksasa

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: one enormous, slightly crooked bamboo coffee house with several open floors, balconies, slides and game corners, the silliest and proudest building in the village. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K7. Tribun layar tancap

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: a round sunken square with grassy terraces like an amphitheatre around a stage and a giant cloth cinema screen, food carts along the upper edge. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

### K8. Pesta tujuh belasan

```text
Concept art for the main lobby of a Roblox farming game set in an Indonesian village: a wide, busy hangout place where players meet, buy coffee and snacks at an angkringan, watch an open-air cinema and play small village games. Idea: an independence day village party that never ends, red and white flags everywhere, a greased pole with prizes, sack races, tug of war and long food tables. Wide shot, stylized 3D, chunky shapes, warm and funny. You decide the layout. No text, no logos, no user interface. 16:9.
```

## TAHAP 2: DETAIL (setelah konsepnya dipilih)

Bagian ini ditulis untuk denah pertama dan akan disesuaikan dengan konsep yang menang.

- Prompt 1 sampai 3: lampirkan juga `denah_lobby.png` dan satu foto desa dari game supaya gayanya nyambung.
- Kalau nomor 1 sudah cocok, lampirkan itu ke semua prompt berikutnya supaya bangunannya sama.
- **Lembar model** dipakai untuk membuat model 3D. Yang penting bentuknya jelas dari depan dan samping.
- Tulisan di papan boleh salah eja, nanti aku tulis ulang di game.

## SUASANA (paling penting, kerjakan dulu)

### 1. Seluruh lobby dari atas, siang (16:9)

```text
Bird's-eye view of a lively village hangout square, the social heart of a farming village. In the middle a wide open oval plaza paved with warm worn stone. At the back a long open-sided bamboo and wood coffee hall with a big clay tile roof. On the right an outdoor cinema: a large white cloth screen on bamboo poles, with long benches and red mats in front of it. On the left a natural fish pond with three small thatched huts on stilts over the water, joined by bamboo bridges. In the front right a curved row of colourful wooden game stalls and a sack race track. In the front a bamboo entrance gate beside an asphalt ring road and a small motorbike taxi stand. Two huge banyan trees give shade. Many small groups of villagers chat, eat and play. Bright warm late-morning light. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 2. Seluruh lobby dari atas, malam (16:9)

```text
The same bird's-eye view of a lively village hangout square at night. Oval stone plaza in the middle, long open coffee hall glowing from inside at the back, outdoor cinema with a lit white screen on the right, fish pond with three thatched huts on stilts and light reflected in the water on the left, colourful game stalls with lanterns in the front right, bamboo entrance gate in the front, a campfire with log seats near the pond, two huge banyan trees lit from below. Night, deep blue sky with stars, warm yellow light from hanging bulbs and woven bamboo lanterns, small pools of light with darker edges. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 3. Pandangan pertama pemain saat muncul (16:9)

```text
Eye-level view just inside a bamboo entrance gate, looking into a busy village hangout square in the evening. The wide stone plaza leads the eye to a big glowing open-sided coffee hall straight ahead. The outdoor cinema screen shines on the right, a pond with small thatched huts and a campfire on the left. Strings of warm bulbs run from the gate to the hall. Blocky game characters walk, sit and laugh. The scene feels welcoming, crowded and wide. Night, deep blue sky with stars, warm yellow light from hanging bulbs and woven bamboo lanterns, small pools of light with darker edges. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

## WARKOP DAN ANGKRINGAN

### 4. Suasana di dalam dan depan warkop (16:9)

```text
A big open-sided Indonesian village coffee hall seen from the front, bamboo columns in V shapes, clay tile roof, many woven lanterns under the roof. Inside: a long wooden counter with glass jars of crackers, trays of fried snacks, a big kettle on a charcoal stove, steam rising, instant noodle bowls, and shelves of colourful sachets hanging in strips. Long shared tables with benches, and a raised mat area for sitting on the floor. A hand-painted sign reads "WARKOP DESA". Night, deep blue sky with stars, warm yellow light from hanging bulbs and woven bamboo lanterns, small pools of light with darker edges. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 5. Lembar model: bangunan warkop (16:9)

```text
Model reference sheet: the same single object shown four times on a plain light grey background, front view, side view, back view and three-quarter view, all at the same scale, evenly lit, no perspective distortion in the front and side views, a simple blocky game character 5 units tall beside it for scale. The object: a wide open-sided village coffee hall, twice as wide as deep, clay tile roof with a raised middle section, bamboo columns in V shapes on stone feet, low wooden floor with two steps, half-height bamboo railing at the sides, long counter along the back wall, sign board "WARKOP DESA" on the front of the roof. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 6. Lembar model: gerobak angkringan (16:9)

```text
Model reference sheet: the same single object shown four times on a plain light grey background, front view, side view, back view and three-quarter view, all at the same scale, evenly lit, no perspective distortion in the front and side views, a simple blocky game character 5 units tall beside it for scale. The object: a traditional Javanese angkringan food cart made of dark wood with a small curved tile roof, two large spoked wheels, a counter full of small rice packets in banana leaf and satay skewers, three kettles on charcoal, one hanging oil lamp, and a long bench attached at the front. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 7. Lembar makanan dan minuman (1:1)

```text
Item sheet of twelve separate stylized 3D game items in a neat 4 by 3 grid on a plain light background, chunky and easy to recognise at small size: glass of black coffee with grounds, iced milk coffee in a plastic bag with a straw, iced tea in a big glass mug, bowl of instant noodles with egg, plate of fried tofu and tempeh, banana fritters, rice packet in banana leaf, quail egg satay, grilled corn, jar of crackers, peanuts in a paper cone, ginger drink in a clay cup. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 1:1.
```

## LAYAR TANCAP

### 8. Suasana nonton bareng (16:9)

```text
An outdoor village cinema seen from behind the audience. A very large white cloth screen stretched between tall bamboo poles with ropes, showing a funny scene of a village policeman chasing a goat. People sit on red woven mats in front and on long wooden benches behind, some on parked motorbikes. An old film projector on a wooden table throws a visible beam of light, two big horn loudspeakers hang on poles, a peanut seller walks by. Night, deep blue sky with stars, warm yellow light from hanging bulbs and woven bamboo lanterns, small pools of light with darker edges. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 9. Lembar model: layar dan proyektor (16:9)

```text
Model reference sheet: the same single object shown four times on a plain light grey background, front view, side view, back view and three-quarter view, all at the same scale, evenly lit, no perspective distortion in the front and side views, a simple blocky game character 5 units tall beside it for scale. The object: an outdoor cinema screen, 30 units wide and 16 high, white cloth with a black border tied with ropes to a thick bamboo frame, stone weights at the feet, red and white bunting on top, a horn loudspeaker on each side. Next to it, shown separately, an old film projector on a small wooden table. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

## KOLAM DAN SAUNG

### 10. Suasana kolam ikan (16:9)

```text
A natural fish pond in a village hangout place, with orange and white koi in clear green-blue water, a stone edge, water lilies and banana plants. Three small thatched bamboo huts on stilts stand over the water with floor mats, low tables and white curtains, joined by bamboo bridges with railings. Someone fishes from a small wooden deck. A big campfire with log seats burns on the shore. Early evening, golden and blue light, lantern reflections on the water. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 11. Lembar model: saung di atas air dan jembatan (16:9)

```text
Model reference sheet: the same single object shown four times on a plain light grey background, front view, side view, back view and three-quarter view, all at the same scale, evenly lit, no perspective distortion in the front and side views, a simple blocky game character 5 units tall beside it for scale. The object: a small square thatched bamboo hut on stilts, open on all sides, with a low railing, tied white curtains at the corners, a floor mat, a low table and one woven lantern. Next to it, shown separately, a short arched bamboo bridge section with railings that can be repeated. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

## MINIGAME

### 12. Suasana deretan minigame (16:9)

```text
A curved row of small colourful wooden stalls at an Indonesian village fair, each with a striped cloth roof and hanging prizes: a ring toss with bottles, a guess-the-chilli-price stall with a big scale and red chillies, an arm wrestling table with a bell. Beside them a sack race track with chalk lanes, flags and players hopping in burlap sacks. Red and white bunting everywhere, cheering crowd. Late afternoon, warm sun. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 13. Lembar model: tiga lapak permainan (16:9)

```text
Model reference sheet on a plain light grey background, evenly lit, three different small wooden game stalls side by side, each shown in front view on the top row and three-quarter view on the bottom row, same scale, a simple blocky game character 5 units tall for scale. Stall one: ring toss, pink and white striped roof, rows of bottles. Stall two: chilli price guessing, orange and white striped roof, big hanging scale, baskets of chillies. Stall three: arm wrestling, purple and white striped roof, sturdy table with two grips and a bell. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 14. Panjat pinang (event ramai-ramai) (3:4)

```text
A tall greased palm trunk in the middle of a village square, with a wheel of prizes hanging at the top: a bicycle, a rice cooker, a bucket, snacks and flags. A pile of laughing blocky game characters climb on each other's shoulders to reach it while a crowd cheers. Red and white decoration, sunny day. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 3:4.
```

## AKSES KE LAHAN DAN GAPURA

### 15. Lembar model: pangkalan ojek (16:9)

```text
Model reference sheet: the same single object shown four times on a plain light grey background, front view, side view, back view and three-quarter view, all at the same scale, evenly lit, no perspective distortion in the front and side views, a simple blocky game character 5 units tall beside it for scale. The object: a small village motorbike taxi stand, green painted wooden shelter with a corrugated metal roof, a bench, a chalk board with destinations, a sign "OJEK KE LAHAN", helmets on hooks, and two old motorbikes parked in front. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

### 16. Lembar model: gapura lobby (16:9)

```text
Model reference sheet: the same single object shown four times on a plain light grey background, front view, side view, back view and three-quarter view, all at the same scale, evenly lit, no perspective distortion in the front and side views, a simple blocky game character 5 units tall beside it for scale. The object: a wide welcoming village gate, two stacked red brick pillars with carved stone tops, a bamboo arch with a small thatched roof between them, a big wooden sign with empty space for a name, one woven lantern on each side. The opening is wide enough for six people. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

## WARGA

### 17. Lembar karakter penghuni lobby (16:9)

```text
Character sheet of five stylized blocky game characters in the proportions of a Roblox avatar, full body, front view, on a plain light background: a cheerful coffee stall mother with a headscarf and apron, a skinny angkringan seller with a cap and a towel on his shoulder, a sleepy motorbike taxi driver in a green jacket, a loud fairground announcer with a megaphone and a batik shirt, a proud old film projectionist with thick glasses. Big heads, exaggerated friendly expressions, simple three-colour outfits. Style: stylized 3D game environment render that looks like a high quality Roblox game, cartoonish realism, chunky rounded shapes slightly thicker than real life, hand-painted wood, bamboo, thatch and clay tile textures, rural Central Java village in Indonesia, clean readable silhouettes. No real brands or logos, no user interface, no watermark. Aspect ratio 16:9.
```

## TAHAP 3: LOBBY YANG SUDAH JADI, DIBIKIN RAME DAN TERANG (2026-12-26)

Lampirkan foto yang disebut (ada di `assets/lobby/refs/`), lalu tempel promptnya. Simpan hasilnya di folder yang sama sebagai `rame_1.png`, `rame_2.png` dan seterusnya.

### R1. Dari gerbang (lampirkan `malam_1_dari_gerbang.jpg`)

```text
Edit the attached screenshot of my Roblox game. Keep the same camera, the same place and everything already in it exactly where it is: the giant banyan with lanterns in the middle, the two food stalls on the left, the cinema screen, the campfire and the pond with bamboo huts on the right, the dirt paths, the mountains and the night sky.

It is the lobby of a farming game set in an Indonesian village, where players hang out between harvests. Right now it is too dark and too empty. Add things that make it lively at night, and make every new thing a real spot where a group of 3 to 6 players can sit, stand or play together, with its own warm light, so that from the gate you see several glowing places to walk to.

Invent 5 new spots yourself, different from each other and typical of an Indonesian village evening. Put them on the empty lawns and beside the paths, never on the paths. Also light the paths so the way to each spot is clear.

Rules: few and big things, not many small ones. No clutter in the sky. Leave some open lawn. Every light must come from an object you can see, such as a lamp, a lantern, a fire or a lit sign. Night stays night, but the ground, the paths and the characters are easy to see. Add about 12 villagers in small groups using the spots.

Style: the same as the screenshot, chunky low-poly shapes with textured wood, bamboo, brick and tin, Roblox characters, warm light against a blue night. No photorealism, no user interface, no readable text, no watermark. Wide 16:9 image.
```

### R2. Dari atas, untuk tahu letaknya (lampirkan `malam_2_dari_atas.jpg` dan hasil R1 yang dipilih)

```text
The first attached picture is my Roblox game lobby seen from above at night. The second is a concept of the same lobby seen from the gate, with new lit hangout spots. Edit the first picture: add the same new spots from the second picture, in the places where they would stand seen from above, with their warm pools of light and the lit paths.

Keep the camera, the ring road, the paths, the banyan, the food stalls, the cinema, the pond, the campfire, the race track, the pole, the gate and the houses exactly where they are. Spread the new spots so that no part of the lobby is dark or empty and no two touch, and leave open lawn between them. Nothing stands on a path or on the road.

Same chunky low-poly Roblox style. No user interface, no readable text, no arrows, no labels, no watermark. Wide 16:9 image.
```

### R3. Satu spot dari dekat, untuk dibuat di Blender (lampirkan hasil R1 yang dipilih; ganti bagian dalam kurung)

```text
From the attached concept, draw only this one hangout spot: [NAME THE SPOT, for example the bamboo stage with drums]. Show it alone on a plain light grey background, three-quarter view from slightly above, evenly lit so all its parts are clear, with one Roblox character standing next to it for scale. Same chunky low-poly shapes and textured materials as the concept. Show clearly where its light comes from and where players sit or stand. No text, no labels, no watermark.
```
