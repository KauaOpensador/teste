# Debug do Collect (client → server → Touched)

## Objetivo
Descobrir:
1) se o **client** está disparando `requestCollect` corretamente (1 vez por ciclo)
2) se o **server** está recebendo o `character` certo (não nil / não errado)
3) se o sistema de **Touched/fields** está criando **múltiplas conexões** por clique
4) se a validação de distância (`isNearField`) está sendo chamada com os argumentos corretos

---

## Passo 1 — Debug no client (CollectClient.luau)
Arquivo: `src/client/Services/CollectClient.luau`

1) No topo de `CollectSystem()`, crie:
- `local fireCount = 0`

2) Antes do `networker:fire("requestCollect")`, adicione:
- `fireCount += 1`
- `print("[CollectClient] fireCount=", fireCount)`

**O que observar:**
- Segurando o botão, `fireCount` deve aumentar de forma previsível.
- Se aumentar “demais”/muito rápido, seu loop está spamando requests.

---

## Passo 2 — Debug no server (CollectService.luau)
Arquivo: `src/server/Managers/CollectService.luau`

No começo de `function CollectService:requestCollect(character)` adicione:
- `print("[CollectService] requestCollect character=", character)`
- `print("[CollectService] typeof(character)=", typeof(character))`
- `local plr = character and Players:GetPlayerFromCharacter(character)`
- `print("[CollectService] resolved player=", plr and plr.Name)`

**O que observar:**
- Se `character` vier `nil` ou `typeof` inesperado, o problema é networking/payload.

---

## Passo 3 — Debug do Touched (evitar “conexões infinitas”)
Ainda em `CollectService.luau`

Você já conecta `fieldsFolder.Touched:Connect(...)` no `init()`.
Adicione um contador:
- `local touchedCount = 0`

Dentro do callback do `Touched`:
- `touchedCount += 1`
- `print("[CollectService] Touched fired=", touchedCount, "hit=", hit and hit.Name)`

**O que observar:**
- Encoste 1 vez: `Touched fired` não deve disparar repetidamente sem encostar de novo.
- Se disparar, pode ter múltiplas conexões sendo criadas em runtime.

---

## Passo 4 — Debug da validação isNearField
No seu código, `isNearField` tem assinatura `isNearField(character, player)`.
Garanta que você está chamando com **os dois parâmetros**.

Adicione no começo de `isNearField`:
- `print("[CollectService] isNearField called", character, player)`

**O que observar:**
- `player` deve ser sempre não-nil quando estiver validando proximidade.

---

## Como me enviar os logs
Cole aqui (poucas linhas):
- 5–15 linhas de `[CollectClient] fireCount`
- 5–15 linhas de `[CollectService] requestCollect ...`
- 5–15 linhas de `[CollectService] Touched fired ...`
- 5–15 linhas de `[CollectService] isNearField called ...`

Aí eu aponto exatamente qual etapa falhou e como corrigir mantendo seu aprendizado (não só “consertar”).
