# TalentCongo

Plateforme de CV et d'offres d'emploi pour le Congo-Brazzaville (Brazzaville, Pointe-Noire).

## Structure du dépôt

```
talentcongo/
├── frontend/              # Le site (HTML/JS), sera connecté à Supabase
│   └── index.html
├── supabase/
│   ├── migrations/        # Schéma de base de données (SQL)
│   │   └── 0001_init_schema.sql
│   └── functions/         # Edge Functions (paiement OpenPay, Gemini, Resend...)
├── .env.example            # Variables d'environnement à renseigner (jamais le .env réel)
└── .gitignore
```

## Étapes du projet

- [x] Étape 1 — Structure du dépôt + schéma de base de données
- [ ] Étape 2 — Edge Function de paiement OpenPay
- [ ] Étape 3 — Edge Function Gemini (génération CV)
- [ ] Étape 4 — Edge Function Resend (emails)
- [ ] Étape 5 — Fonction planifiée d'agrégation d'offres (ACPE, ReliefWeb)
- [ ] Étape 6 — Connexion du frontend à Supabase (auth, lecture des offres)
- [ ] Étape 7 — Espace admin

## Mise en place de Supabase (à faire de ton côté)

1. Crée un projet sur [supabase.com](https://supabase.com)
2. Dans l'onglet SQL Editor, exécute le contenu de `supabase/migrations/0001_init_schema.sql`
3. Copie tes clés (`Project URL` et `anon public key`) dans un fichier `.env` basé sur `.env.example` — **ne commite jamais ce fichier `.env` sur GitHub**
4. Dans Project Settings → Edge Functions → Secrets, ajoute tes clés OpenPay et Gemini (elles ne doivent jamais être dans le code)
