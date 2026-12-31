@locale fr
---
[cart]
title = Panier
items = .input {$count :integer} .match $count
    *   {{{$count} articles}}
    many {{{$count} d’articles}}
    one {{{$count} article}}
    0   {{Votre panier est vide}}
pay = Payer {$total :example.Cents}

[order]
title = Votre commande
thanks = Merci, {$name} !
terms = « Standard » : 5 $ \\ \{gratuit\} dès 50 $

# Où en est le colis.
status = .input {$status :example.Status} .match $status
    packing    {{On prépare votre commande}}
    on-its-way {{Votre commande est en route}}
    delivered  {{Livrée}}
