---
title: "Silent Payments (BIP352)"
categories: ["Carteiras", "Privacidade"]
aliases: ["silent payment", "BIP 352", "Silentium", "BIP 375", "BIP 376", "BIP 392"]
see_also: ["light-clients", "payjoin", "bip353"]
---

Protocolo de endereços estáticos e reutilizáveis (BIP352) em que cada pagamento gera uma saída Taproot diferente, impossível de ligar ao endereço público sem a chave de escaneamento do destinatário.

Dispensa interação entre pagador e recebedor, mas exige que o recebedor escaneie a blockchain, o que é um desafio para clientes leves.
