# DistribPay — Auth Backend Contract (v1)

## Objectif
Ce document définit le *contrat clair et minimal* entre :
- le frontend Flutter (DistribPay App)
- le backend d’authentification

Il permet de :
- brancher un backend *avant même que l’inscription soit finalisée*
- stabiliser l’écran PIN
- gérer la notion de trusted device
- éviter toute refonte plus tard

Le backend décide.
Le frontend applique.

---

## Concepts clés

### 1. Utilisateur (phase actuelle)
L’utilisateur peut exister *sans inscription complète*.

Champs minimaux :
- user_id : string (UUID)
- phone_or_email : string
- device_id : string (hash appareil)
- trusted_device : boolean

---

### 2. Device
Chaque appareil est identifié par un device_id unique.
Un device peut être :
- trusted
- non trusted

---

## Scénario global (flux réel)

1. L’application démarre
2. Flutter appelle le backend
3. Le backend répond :
   - PIN requis ou non
4. Si PIN requis :
   - Flutter affiche l’écran PIN
5. Si PIN correct :
   - validation automatique
   - création de session
6. Si PIN incorrect :
   - feedback visuel uniquement (UI)
7. Si device trusted :
   - écran PIN ignoré

---

## ENDPOINTS

---

### 🔹 1. Bootstrap App

Utilisé *au lancement de l’app*

*Endpoint*