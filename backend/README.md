# CrashGame FBU - Phase 2 : Backend Node.js

Le backend Node.js joue le rôle d'oracle sécurisé entre le Smart Contract Polygon et le Frontend Flutter.
Il assure :
1. **Écoute Blockchain (Listener)** : Surveille le contrat et synchronise la base de données PostgreSQL.
2. **WebSockets (Socket.IO)** : Informe les joueurs en temps réel de l'état du round et du multiplicateur.
3. **API REST** : Sert l'historique des rounds, des sessions et des transactions au frontend.

## Structure

- `src/index.ts` : Point d'entrée principal.
- `src/config/` : Configuration (Env Zod, Winston Logger, Pool PostgreSQL).
- `src/blockchain/` : Listener Ethers.js, Provider WS résilient, ABI du contrat.
- `src/socket/` : Gestionnaire temps réel pour le front.
- `src/routes/` & `src/services/` : Architecture MVC pour l'API REST.
- `src/types/` : Types stricts TypeScript reflétant la base de données et les requêtes.
- `database/schema.sql` : Tables SQL optimisées.

## Installation et démarrage

1. Configurer la base de données :
   Exécuter le script `database/schema.sql` dans votre instance PostgreSQL.

2. Variables d'environnement :
   Copier `.env.example` vers `.env` et remplir les paramètres (RPC Polygon, Clé Admin, adresse du Contrat).

3. Installation :
   ```bash
   npm install
   ```

4. Démarrage en mode Dev (avec hot-reload) :
   ```bash
   npm run dev
   ```

5. Build pour production :
   ```bash
   npm run build
   npm start
   ```
