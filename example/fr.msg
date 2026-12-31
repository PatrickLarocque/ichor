@locale fr
---
[cart]
title = Panier
items = .input {$count :integer} .match $count
    0   {{Votre panier est vide}}
    one {{{$count} article}}
    *   {{{$count} articles}}
pay = Payer {$total :example.Cents}

[order]
title = Votre commande
thanks = Merci, {$name} !

# Où en est le colis.
status = .input {$status :example.Status} .match $status
    packing    {{On prépare votre commande}}
    on-its-way {{Votre commande est en route}}
    delivered  {{Livrée}}
