# Assurance Santé Connect

Plateforme complète de gestion d'assurance santé avec backend Spring Boot et frontend React.

## 🚀 Démarrage Rapide

### Backend + Frontend
```bash
# Installation des dépendances
npm install
cd backend && mvn clean install

# Démarrage (avec H2 par défaut)
cd backend && mvn spring-boot:run
npm run dev
```

### Avec Base de Données Persistante
```bash
# MySQL
mvn spring-boot:run -Dspring-boot.run.profiles=mysql

# PostgreSQL
mvn spring-boot:run -Dspring-boot.run.profiles=postgres
```

## 🗄️ Configuration Base de Données

L'application supporte 3 bases de données :

| Base de Données | Profil | Persistance | Production |
|---|---|---|---|
| **H2** | `h2` (défaut) | Mémoire | ❌ Non |
| **MySQL** | `mysql` | Disque | ✅ Oui |
| **PostgreSQL** | `postgres` | Disque | ✅ Oui |

### Installation des Bases de Données
```bash
# Script automatique (Windows)
.\setup-database.ps1
```

📖 **Guide complet** : [DATABASE_SETUP.md](DATABASE_SETUP.md)


## 📱 Fonctionnalités
- ✅ Gestion des assurés
- ✅ Gestion des polices d'assurance
- ✅ Gestion des consultations médicales
- ✅ Système de prescriptions
- ✅ Gestion des sinistres
- ✅ Notifications par email
- ✅ Interface responsive
