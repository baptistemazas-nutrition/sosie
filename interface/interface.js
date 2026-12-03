"use strict";
(() => {
  const $ = (s, r = document) => r.querySelector(s);
  const contenu = $("#contenu");
  const html = (t) => String(t ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;", "'": "&#39;" }[c]));
  const icone = (nom) => `<svg aria-hidden="true"><use href="#i-${nom}"/></svg>`;
  const pause = (ms) => new Promise((r) => setTimeout(r, ms));
  const nomFichier = (chemin) => String(chemin || "").replace(/[\\/]+$/, "").split(/[\\/]/).pop();
  const parent = (chemin) => String(chemin || "").replace(/[\\/]+$/, "").replace(/[\\/][^\\/]*$/, "");
  const sansExtension = (nom) => String(nom || "").replace(/\.[^.]+$/, "");
  const PROMPT_DEPART = "Lis donnees/FICHE_SOSIE.md et propose-moi un plan d’analyse.";

  const etat = { donnees: null, vue: "chargement", projet: null, tache: null, formulaire: null, info: null, erreur: null, occupe: 0, derniereErreur: null, essayees: new Set() };
  const Essai = { actif: false, fichiers: [], dossiers: [] };

  const Demo = (() => {
    const params = new URLSearchParams(location.search);
    const variante = params.get("demo") || "";
    const maintenant = () => new Date().toISOString().slice(0, 19);
    const ilYa = (h) => new Date(Date.now() - h * 3600e3).toISOString().slice(0, 19);
    const base = "/Users/camille/Documents/Projets sosie";
    const projet = (nom, champs) => Object.assign({ nom, racine: `${base}/${nom}`, existe: true, sosie_le: null, derniere_execution: null, executions: 0, fichiers_reels: 0, scripts: 0 }, champs);
    const donnees = {
      plateforme: params.get("plateforme") || "mac",
      version: "1.6.0",
      rstudio: true,
      vscode: true,
      dossier_projets: base,
      dossier_memorise: true,
      coffre: { chemin: "/Users/camille/Coffre", existe: true, ferme: variante !== "ouvert" },
      projets: variante === "vide" ? [] : [
        projet("COHORTE_SOMMEIL", { sosie_le: ilYa(3), derniere_execution: ilYa(1.2), executions: 6, fichiers_reels: 3, scripts: 4 }),
        projet("ETUDE_HBA1C", { sosie_le: ilYa(80), fichiers_reels: 2 }),
        projet("EXEMPLE_SOSIE", { sosie_le: ilYa(400), derniere_execution: ilYa(390), executions: 1, fichiers_reels: 3, scripts: 1 }),
      ],
    };
    const gras = (t) => `\u001b[1m${t}\u001b[0m`;
    const ok = (t) => `\u001b[32m✓\u001b[0m ${t}`;
    const verification = [gras("Vérification avant de montrer quoi que ce soit à l’IA"), "", "Vérification de 2026-12-03_14h02-11_exemple", "  ✅  resultats/poids_par_sexe.csv — partageable", "  ⚠️  resultats/traitements.csv — à revoir avant de partager : petits effectifs (1 case sous 11)", "       → Regroupe les petites catégories, ou masque les effectifs sous 11.", "", ok("1 fichier(s) partageable(s) copié(s) pour l’IA dans : resultats_verifies/2026-12-03_14h02-11_exemple")];
    const sosie = [gras("Fabrication du sosie"), "  patients.csv : 120 lignes × 8 colonnes", "  visites.xlsx [Visites] : 371 lignes × 5 colonnes", ok("Sosie prêt")];
    const journaux = {
      exemple: [gras("Projet d’exemple (données entièrement fictives)"), ok("Données d’EXEMPLE fictives déposées dans le coffre (patients.csv, visites.xlsx, doses.parquet)"), ok("Script d’exemple : scripts/exemple.py"), ...sosie],
      nouveau: [gras("Nouveau projet"), gras("Rangement des vraies données dans le coffre"), ok("Copié dans le coffre"), ...sosie],
      ajouter: [gras("Ajout de vraies données"), ok("Copié dans le coffre"), ...sosie],
      creer: sosie,
      executer: [gras("Exécution de scripts/exemple.py sur les VRAIES données"), "▶ Exécution sur les VRAIES données, dans le coffre", "  Internet est coupé pour le script : aucune connexion hors de ton ordinateur.", "Patients lus : 120", "", ok("2 fichier(s) produit(s) (vraies données, restent dans le coffre)"), "", ...verification],
      verifier: [gras("Vérification des derniers résultats"), ...verification.slice(2)],
      etat: [gras("Coffre"), ok("Fermé à clé"), gras("Projet"), ok("Sosie à jour"), ok("Protection de l’IA active")],
      seance: [gras("Séance sur les vraies données, sans IA"), ok("Copie de travail prête dans le coffre")],
      version: ["sosie 1.6.0"],
    };
    const taches = {};
    let compteur = 0;
    const trouver = (racine) => donnees.projets.find((p) => p.racine === racine);
    function appliquer(liste) {
      const [action, ...reste] = liste;
      if (action === "exemple") {
        donnees.projets = donnees.projets.filter((p) => p.nom !== "EXEMPLE_SOSIE");
        donnees.projets.push(projet("EXEMPLE_SOSIE", { racine: `${reste[0] || base}/EXEMPLE_SOSIE`, sosie_le: maintenant(), fichiers_reels: 3, scripts: 1 }));
        donnees.coffre.ferme = true;
      }
      if (action === "nouveau") {
        const [nom, dossier, , ...fichiers] = reste;
        donnees.projets.push(projet(nom, { racine: `${dossier}/${nom}`, fichiers_reels: fichiers.length, sosie_le: fichiers.length ? maintenant() : null }));
        donnees.coffre.ferme = fichiers.length > 0;
      }
      const p = trouver(reste[0]);
      if (action === "ajouter" && p) Object.assign(p, { fichiers_reels: p.fichiers_reels + reste.length - 2, sosie_le: maintenant() });
      if (action === "creer" && p) p.sosie_le = maintenant();
      if (action === "executer" && p) Object.assign(p, { executions: p.executions + 1, derniere_execution: maintenant() });
      if (["ajouter", "creer"].includes(action)) donnees.coffre.ferme = true;
      if (action === "seance") donnees.coffre.ferme = false;
    }
    function appeler(quoi, p) {
      return pause(quoi === "etat" ? 300 : 60).then(() => {
        if (quoi === "etat") return JSON.stringify(donnees);
        if (quoi === "pret") return params.has("essai") ? "essai" : "";
        if (quoi === "resultat-essai") {
          window.sosieResultatEssai = p.texte;
          return "";
        }
        if (quoi === "choisir-fichiers") return /script/.test(p.invite) ? [`${p.depart || base}/analyse.R`] : [`/Users/camille/Téléchargements/patients.csv`, `/Users/camille/Téléchargements/visites.xlsx`];
        if (quoi === "choisir-dossier") return "/Users/camille/Documents/Recherche";
        if (quoi === "commande") {
          const [c, valeur] = p.liste;
          if (c === "fermer-coffre") donnees.coffre.ferme = true;
          if (["ouvrir-coffre", "ouvrir-donnees", "spotlight-ouvrir"].includes(c)) donnees.coffre.ferme = false;
          if (c === "ouvrir-resultats-reels") {
            const pr = trouver(valeur);
            if (!pr || !pr.executions) throw new Error("Aucun lancement pour l’instant.");
            donnees.coffre.ferme = false;
          }
          if (c === "memoriser-dossier") Object.assign(donnees, { dossier_projets: valeur, dossier_memorise: true });
          if (c === "exporter-donnees") {
            const pr = trouver(valeur);
            const destination = p.liste[2] || "";
            if (!pr || !destination) throw new Error("Choisis un dossier.");
            if (destination === pr.racine || destination.startsWith(pr.racine + "/")) throw new Error("Choisis un dossier hors du projet : l’IA lit tout ce qui s’y trouve.");
            return `${destination}/${pr.nom} - vraies données\n`;
          }
          return "";
        }
        if (quoi === "tache") {
          const id = "t" + (++compteur);
          taches[id] = { liste: p.liste, lignes: journaux[p.liste[0]] || journaux.creer, i: 0 };
          return id;
        }
        if (quoi === "suivre") {
          const t = taches[p.tache];
          const lot = t.lignes.slice(t.i, t.i + 1);
          t.i += lot.length;
          const fini = t.i >= t.lignes.length;
          if (fini && !t.applique) {
            t.applique = true;
            appliquer(t.liste);
          }
          return { texte: lot.map((l) => l + "\n").join(""), position: t.i, fini, code: fini ? 0 : null };
        }
        return "";
      });
    }
    return { actif: params.has("demo"), appeler };
  })();

  const pont = (() => {
    const mac = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.sosie;
    const win = window.chrome && window.chrome.webview;
    let numero = 0;
    const attentes = new Map();
    window.sosieRecevoir = (r) => {
      if (typeof r === "string") {
        try { r = JSON.parse(r); } catch (e) { return; }
      }
      const attente = attentes.get(r.numero);
      if (!attente) return;
      attentes.delete(r.numero);
      if (r.ok) attente.resoudre(r.valeur);
      else attente.rejeter(new Error(r.erreur || "Erreur inconnue"));
    };
    if (win) win.addEventListener("message", (e) => window.sosieRecevoir(e.data));
    function appeler(quoi, params = {}) {
      if (Demo.actif) return Demo.appeler(quoi, params);
      if (!mac && !win) return Promise.reject(new Error("Cette page s’ouvre depuis l’application Sosie."));
      return new Promise((resoudre, rejeter) => {
        const n = ++numero;
        attentes.set(n, { resoudre, rejeter });
        const message = Object.assign({ numero: n, quoi }, params);
        if (mac) mac.postMessage(message);
        else win.postMessage(message);
      });
    }
    return { appeler };
  })();

  const surWindows = () => etat.donnees && etat.donnees.plateforme === "windows";
  const explorateur = () => (surWindows() ? "l’Explorateur" : "le Finder");
  const Explorateur = () => (surWindows() ? "L’Explorateur" : "Le Finder");
  const sep = () => (surWindows() ? "\\" : "/");
  const horsLigne = () => (surWindows() ? "sur ton ordinateur" : "Internet coupé");
  const commande = (...liste) => pont.appeler("commande", { liste });

  const jour = new Intl.DateTimeFormat("fr-FR", { day: "numeric", month: "long" });
  const jourAnnee = new Intl.DateTimeFormat("fr-FR", { day: "numeric", month: "long", year: "numeric" });
  function quand(iso) {
    if (!iso) return "";
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return "";
    const minuit = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime();
    const maintenant = new Date();
    const ecart = Math.round((minuit(maintenant) - minuit(d)) / 864e5);
    const heure = `${d.getHours()} h ${String(d.getMinutes()).padStart(2, "0")}`;
    if (ecart <= 0) return `aujourd’hui à ${heure}`;
    if (ecart === 1) return `hier à ${heure}`;
    if (ecart < 7) return `il y a ${ecart} jours`;
    return "le " + (d.getFullYear() === maintenant.getFullYear() ? jour : jourAnnee).format(d);
  }
  const cleChemin = (c) => {
    const t = String(c || "").replace(/[\\/]+$/, "").replace(/^\/private(?=\/(var|tmp|etc)\/)/, "");
    return surWindows() ? t.replace(/\//g, "\\").toLowerCase() : t;
  };
  const pluriel = (n, un, plusieurs) => `${n} ${n > 1 ? plusieurs : un}`;
  const nettoyerNom = (t) => String(t || "").trim().replace(/\s+/g, "_").replace(/[/:\\]/g, "-").replace(/^[.~]+/, "");

  function soignerTypographie(racine) {
    const marcheur = document.createTreeWalker(racine, NodeFilter.SHOW_TEXT, {
      acceptNode: (n) => (n.parentElement && n.parentElement.closest("code, .journal, .chemin, .valeur, .elements, .carte-coffre span, .verdicts .fichier, textarea") ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT),
    });
    for (let n = marcheur.nextNode(); n; n = marcheur.nextNode()) {
      const t = n.nodeValue;
      const s = t.replace(/ ([;!?])/g, " $1").replace(/ :/g, " :").replace(/« /g, "« ").replace(/ »/g, " »");
      if (s !== t) n.nodeValue = s;
    }
  }

  async function rafraichir(choisirSiBesoin = true) {
    try {
      const brut = await pont.appeler("etat");
      etat.donnees = typeof brut === "string" ? JSON.parse(brut) : brut;
      etat.erreur = null;
    } catch (e) {
      etat.erreur = e.message;
    }
    const projets = (etat.donnees && etat.donnees.projets) || [];
    if (etat.projet) {
      const trouve = projets.find((p) => cleChemin(p.racine) === cleChemin(etat.projet));
      etat.projet = trouve ? trouve.racine : null;
    }
    if (choisirSiBesoin && !etat.projet && projets.length && etat.vue !== "nouveau") {
      etat.projet = plusRecent(projets).racine;
    }
    dessinerCoffre();
  }

  function plusRecent(projets) {
    const date = (p) => Math.max(Date.parse(p.derniere_execution || 0) || 0, Date.parse(p.sosie_le || 0) || 0);
    return [...projets].sort((a, b) => date(b) - date(a))[0];
  }

  const projetNomme = (nom) => ((etat.donnees && etat.donnees.projets) || []).find((p) => p.nom === nom) || null;

  function statutProjet(p) {
    if (!p.existe) return "dossier introuvable";
    if (!p.fichiers_reels) return "données à ajouter";
    if (!p.sosie_le) return "sosie à fabriquer";
    if (p.executions) return `lancé ${quand(p.derniere_execution)}`.trim();
    if (p.scripts) return pluriel(p.scripts, "script", "scripts");
    return "prêt pour l’IA";
  }

  function dessinerCoffre() {
    const d = etat.donnees;
    const zone = $("#etat-coffre");
    const liste = $("#liste-projets");
    if (!d) {
      zone.innerHTML = "";
      liste.innerHTML = "";
      return;
    }
    const c = d.coffre || {};
    let carte;
    if (!c.existe) {
      carte = `<div class="carte-coffre">${icone("cadenas")}<strong>Coffre à créer</strong><span>il le sera au premier projet</span></div>`;
    } else if (c.ferme) {
      carte = `<div class="carte-coffre">${icone("cadenas")}<strong>Coffre fermé à clé</strong><span title="${html(c.chemin)}">${html(abreger(c.chemin))}</span></div>`;
    } else {
      carte = `<div class="carte-coffre ouvert">${icone("cadenas-ouvert")}<strong>Coffre ouvert</strong><span title="${html(c.chemin)}">${html(abreger(c.chemin))}</span><button class="refermer" type="button" data-action="refermer">Refermer à clé</button></div>`;
    }
    const t = etat.tache;
    const bandeau = t && !t.fini && etat.vue !== "action"
      ? `<button class="tache-cours" type="button" data-action="voir-tache"><span class="rouage"></span><span>${html(t.titre)}</span></button>`
      : "";
    zone.innerHTML = carte + bandeau;
    const projets = d.projets || [];
    liste.innerHTML = projets.length
      ? projets.map((p) => {
        const choisi = p.racine === etat.projet && etat.vue === "projet";
        return `<li><button type="button" data-action="projet" data-racine="${html(p.racine)}" aria-current="${choisi}"><span class="nom">${html(p.nom)}</span><span class="detail">${html(statutProjet(p))}</span></button></li>`;
      }).join("")
      : `<li><p class="vide">Aucun projet pour l’instant.</p></li>`;
    soignerTypographie($("aside.coffre"));
  }

  function abreger(chemin) {
    const s = String(chemin || "");
    const m = s.match(/^(\/Users\/[^/]+|[A-Za-z]:\\Users\\[^\\]+)(.*)$/);
    return m ? "~" + m[2] : s;
  }

  function projetActif() {
    const projets = (etat.donnees && etat.donnees.projets) || [];
    return projets.find((p) => p.racine === etat.projet) || null;
  }

  function afficher(vue) {
    etat.vue = vue;
    document.body.dataset.vue = vue;
    dessinerCoffre();
    const rendus = { chargement: vueChargement, accueil: vueAccueil, absent: vueAbsent, projet: vueProjet, vraies: vueVraies, nouveau: vueNouveau, ajouter: vueAjouter, action: vueAction, reglages: vueReglages, info: vueInfo };
    contenu.innerHTML = (rendus[vue] || vueAccueil)();
    soignerTypographie(contenu);
    contenu.scrollTop = 0;
    const focus = contenu.querySelector("[autofocus]");
    if (focus) focus.focus();
    if (vue === "action") majJournalComplet();
  }

  function vueChargement() {
    return `<div class="chargement"><div><div class="rouage"></div>Ouverture de Sosie…</div></div>`;
  }

  function vueAbsent() {
    return `<section class="page accueil">
      <h1 class="titre-page">Sosie n’est pas encore installé ici.</h1>
      <p class="sous-titre">L’installation télécharge ce qu’il faut (quelques minutes, une connexion Internet suffit), puis vérifie que tout marche sur des données fictives.</p>
      <div class="rangee"><button class="bouton principal grand" type="button" data-action="reparer">Installer Sosie</button></div>
      ${etat.erreur ? `<div class="probleme"><p>${html(etat.erreur)}</p></div>` : ""}
    </section>`;
  }

  function vueAccueil() {
    const slogan = "Ton code avec l’IA.\nTes données sans elle.";
    return `<section class="page accueil">
      <h1 class="titre-page slogan double" data-double="${html(slogan)}">${html(slogan)}</h1>
      <ol class="triptyque">
        <li class="volet volet-coffre"><span class="numero-volet">1</span>${icone("cadenas")}<strong>Tes vraies données, au coffre</strong><span>Fermé à clé : ni l’IA ni aucun autre programme ne les lit.</span></li>
        <li class="volet volet-sosie"><span class="numero-volet">2</span>${icone("double")}<strong>Ton code, avec l’IA</strong><span>Dans l’outil de ton choix, sur le sosie : un double fictif, mêmes colonnes, aucune vraie valeur.</span></li>
        <li class="volet volet-tampon"><span class="numero-volet">3</span>${icone("code")}<strong>Ton code, sur les vraies données</strong><span>Ton IA fermée, tu le reprends sur tes vraies données, dans ton logiciel.</span></li>
      </ol>
      <div class="rangee">
        <button class="bouton principal grand" type="button" data-action="nouveau">${icone("plus")}Créer mon premier projet</button>
        <button class="bouton grand" type="button" data-action="exemple">Essayer avec des données d’exemple</button>
      </div>
      <p class="note">${icone("bouclier")}Sosie fonctionne entièrement sur cet ordinateur.</p>
    </section>`;
  }

  function constat(nom, texte, attention = false) {
    return `<span class="constat${attention ? " attention" : ""}">${icone(attention ? "revoir" : nom)}${html(texte)}</span>`;
  }

  function boutonsOutils(principal) {
    const d = etat.donnees || {};
    const classe = (premier) => `bouton${principal && premier ? " principal" : ""}`;
    return (d.vscode ? `<button class="${classe(true)}" type="button" data-action="vscode">${icone("code")}Ouvrir dans VS Code</button>` : "")
      + (d.rstudio ? `<button class="${classe(!d.vscode)}" type="button" data-action="rstudio-projet">${icone("code")}Ouvrir dans RStudio</button>` : "")
      + `<button class="${classe(!d.vscode && !d.rstudio)}" type="button" data-action="dossier-projet">${icone("dossier")}Ouvrir le dossier du projet</button>`;
  }

  function vueProjet() {
    const p = projetActif();
    if (!p) return vueAccueil();
    if (!p.existe) {
      return `<section class="page">
        <h1 class="titre-page">${html(p.nom)}</h1>
        <p class="chemin"><span>${html(p.racine)}</span></p>
        <div class="probleme"><p>Le dossier de ce projet est introuvable : il a peut-être été déplacé ou renommé. Ses vraies données sont toujours dans le coffre.</p></div>
      </section>`;
    }
    const donneesOk = p.fichiers_reels > 0;
    const sosieOk = donneesOk && !!p.sosie_le;
    const scriptsOk = p.scripts > 0;
    const lance = p.executions > 0;
    const suivante = !sosieOk ? 1 : !scriptsOk ? 2 : 3;
    const numero = (n) => n < suivante
      ? `<span class="numero fait" title="Fait">${icone("ok")}</span>`
      : `<span class="numero${n === suivante ? " suivante" : ""}">${n}</span>`;
    const bouton = (n, action, texte, extra = "") => `<button class="bouton${n === suivante ? " principal" : ""}" type="button" data-action="${action}"${extra}>${texte}</button>`;
    const quantite = pluriel(p.fichiers_reels, "fichier", "fichiers") + " au coffre";
    const etat1 = !donneesOk
      ? constat("", "Aucune donnée pour l’instant", true)
      : !sosieOk
        ? constat("cadenas", quantite) + constat("", "Sosie pas encore fabriqué", true)
        : constat("cadenas", quantite) + constat("double", `Sosie fabriqué ${quand(p.sosie_le)}`);
    const actions1 = !donneesOk
      ? bouton(1, "ajouter", "Ajouter des données…")
      : !sosieOk
        ? bouton(1, "creer", "Fabriquer le sosie") + `<button class="bouton" type="button" data-action="ajouter">Ajouter des données…</button>`
        : `<button class="bouton" type="button" data-action="ajouter">Ajouter des données…</button><button class="bouton discret" type="button" data-action="creer">Refaire le sosie</button>`;
    const astuce = sosieOk && !scriptsOk
      ? `<p class="astuce">Pour commencer, demande à l’IA : <span class="citation">« ${html(PROMPT_DEPART)} »</span><button class="lien" type="button" data-action="copier" data-texte="${html(PROMPT_DEPART)}">Copier</button></p>`
      : "";
    const etat2 = scriptsOk ? constat("code", `${pluriel(p.scripts, "script", "scripts")} dans scripts/`) : constat("code", "Pas encore de script");
    return `<section class="page">
      <div class="entete">
        <div>
          <h1 class="titre-page selectionnable">${html(p.nom)}</h1>
          <button class="chemin" type="button" data-action="montrer" data-chemin="${html(p.racine)}" title="Afficher dans ${explorateur()}">${icone("dossier")}<span>${html(abreger(p.racine))}</span></button>
        </div>
      </div>
      <ol class="parcours" aria-label="Les étapes du projet">
        <li class="etape">
          ${numero(1)}
          <div><h3>Tes vraies données, au coffre</h3><p>Fermé à clé : aucune IA ne peut les lire.</p><div class="constats">${etat1}</div></div>
          <div class="actions">${actions1}</div>
        </li>
        <li class="etape">
          ${numero(2)}
          <div><h3>Ton code, avec l’IA</h3><p>Avec l’outil et l’IA de ton choix (VS Code, RStudio, Positron, Cursor…), dans le dossier du projet : l’IA n’y voit que le sosie.</p><div class="constats">${etat2}</div>${astuce}</div>
          <div class="actions">${boutonsOutils(suivante === 2)}</div>
        </li>
        <li class="etape">
          ${numero(3)}
          <div><h3>Ton code, sur les vraies données</h3><p>Ton IA fermée, tu reprends ton code sur tes vraies données, dans ton logiciel habituel.</p></div>
          <div class="actions"><button class="bouton${suivante === 3 ? " principal" : ""}" type="button" data-action="travailler"${donneesOk ? "" : " disabled"}>Travailler sur les vraies données…</button></div>
        </li>
      </ol>
      <div class="montrer-ia">
        ${icone("tampon")}
        <h3>Montrer des résultats à l’IA</h3>
        <p>Sosie lance ton script dans le coffre, ${horsLigne()}, et ne copie pour l’IA que les résultats sans risque.${lance ? ` Dernier lancement ${quand(p.derniere_execution)}.` : ""}</p>
        <div class="rangee">
          <button class="bouton" type="button" data-action="executer"${sosieOk ? "" : " disabled"}>Lancer un script…</button>
          ${lance ? `<button class="bouton" type="button" data-action="vrais-resultats">Voir les vrais résultats</button><button class="bouton discret" type="button" data-action="resultats">Résultats pour l’IA</button>` : ""}
        </div>
      </div>
      <div class="pied-projet">
        <button class="bouton discret" type="button" data-action="verifier"${lance ? "" : " disabled"}>${icone("tampon")}Revérifier les résultats</button>
        <button class="bouton discret" type="button" data-action="etat-projet">${icone("bouclier")}Vérifier la protection</button>
        <button class="bouton discret" type="button" data-action="ouvrir-coffre">${icone("cadenas-ouvert")}Ouvrir le coffre du projet…</button>
      </div>
    </section>`;
  }

  function vueVraies() {
    const p = projetActif();
    if (!p) return vueAccueil();
    const d = etat.donnees || {};
    return `<section class="page">
      <h1 class="titre-page">Travailler sur les vraies données, sans IA</h1>
      <p class="sous-titre">${html(p.nom)}</p>
      <div class="suite coffre-ouvert">
        <h3>Ferme d’abord tes outils d’IA</h3>
        <p>Sosie prépare dans le coffre une copie de travail : tes scripts et tes vraies données, aux mêmes noms que le sosie. Ton code s’y lance tel quel. Le coffre reste ouvert jusqu’à ce que tu le refermes.</p>
        <div class="rangee">
          ${d.rstudio ? `<button class="bouton principal" type="button" data-action="seance" data-outil="rstudio">Ouvrir dans RStudio</button>` : ""}
          <button class="bouton${d.rstudio ? "" : " principal"}" type="button" data-action="seance" data-outil="dossier">Ouvrir le dossier</button>
          <button class="bouton discret" type="button" data-action="retour-projet">Annuler</button>
        </div>
      </div>
      <div class="suite">
        <h3>Besoin de tes fichiers ailleurs ?</h3>
        <p>Sosie peut en sortir une copie, dans le dossier de ton choix, hors du projet. Cette copie n’est plus protégée par le coffre : garde-la loin de tes outils d’IA.</p>
        <div class="rangee"><button class="bouton prudence" type="button" data-action="recuperer">Récupérer une copie hors du coffre…</button></div>
      </div>
    </section>`;
  }

  function formulaireVide() {
    const d = etat.donnees || {};
    let dossier = d.dossier_projets || "";
    const projets = d.projets || [];
    if (!d.dossier_memorise && projets.length) dossier = parent(plusRecent(projets).racine) || dossier;
    return { nom: "", nomAuto: false, dossier, elements: [], genre: null, mode: "deplacer" };
  }

  function blocDonnees(f, titre, aide, contexte) {
    const choisis = f.elements.length
      ? `<ul class="elements">${f.elements.map((e) => `<li title="${html(e)}">${icone(f.genre === "dossier" ? "dossier" : "fichier")}<span>${html(nomFichier(e))}</span></li>`).join("")}</ul>`
      : "";
    const modes = f.elements.length ? `
      <div class="modes" role="radiogroup" aria-label="Déplacer ou copier">
        <button class="mode" type="button" role="radio" data-action="mode" data-mode="deplacer" aria-checked="${f.mode === "deplacer"}"><strong>Les déplacer au coffre</strong><span>Recommandé : une seule copie, protégée.</span></button>
        <button class="mode" type="button" role="radio" data-action="mode" data-mode="copier" aria-checked="${f.mode === "copier"}"><strong>Les copier</strong><span>L’original reste où il est : supprime-le ensuite.</span></button>
      </div>` : "";
    return `<div class="champ">
      <span class="etiquette">${titre}</span>
      <p class="aide">${aide}</p>
      <div class="segments">
        <button class="bouton${f.elements.length ? "" : " principal"}" type="button" data-action="choisir-fichiers">${icone("fichier")}Des fichiers…</button>
        <button class="bouton" type="button" data-action="choisir-dossier-donnees">${icone("dossier")}Un dossier…</button>
        ${contexte === "ajouter" ? `<button class="bouton discret" type="button" data-action="deposer">Les déposer moi-même…</button>` : ""}
      </div>
      ${choisis}${modes}
    </div>`;
  }

  function cheminProjet(f) {
    const propre = nettoyerNom(f.nom);
    return abreger(f.dossier) + (propre ? sep() + propre : "");
  }

  function vueNouveau() {
    const f = etat.formulaire || (etat.formulaire = formulaireVide());
    const propre = nettoyerNom(f.nom);
    return `<section class="page">
      <h1 class="titre-page">Nouveau projet</h1>
      <p class="sous-titre">Choisis tes vraies données : Sosie les range au coffre et fabrique leur sosie.</p>
      <div class="formulaire">
        ${blocDonnees(f, "Tes vraies données", "CSV, Excel, SAS, SPSS, Stata, Parquet, R…", "nouveau")}
        <div class="champ">
          <label for="nom-projet">Nom du projet</label>
          <input class="saisie" id="nom-projet" type="text" spellcheck="false" autocomplete="off" placeholder="ETUDE_SOMMEIL" value="${html(f.nom)}">
          <p class="apercu-nom" id="apercu-nom">${propre && propre !== f.nom.trim() ? `Le dossier s’appellera <code>${html(propre)}</code>` : ""}</p>
        </div>
        <div class="champ">
          <span class="etiquette">Dossier du projet</span>
          <p class="aide">Celui que tu ouvriras avec l’IA. Il ne contiendra jamais tes vraies données.</p>
          <div class="ligne-choix"><span class="valeur" title="${html(f.dossier)}">${html(cheminProjet(f))}</span><button class="bouton" type="button" data-action="changer-dossier">Changer…</button></div>
        </div>
        <div class="validation">
          <button class="bouton discret" type="button" data-action="creer-sans-donnees"${propre ? "" : " disabled"}>Créer sans données pour l’instant</button>
          <span class="espace"></span>
          <button class="bouton discret grand" type="button" data-action="annuler">Annuler</button>
          <button class="bouton principal grand" type="button" data-action="creer-projet"${propre && f.dossier && f.elements.length ? "" : " disabled"}>Créer le projet</button>
        </div>
      </div>
    </section>`;
  }

  function vueAjouter() {
    const p = projetActif();
    const f = etat.formulaire || (etat.formulaire = { elements: [], genre: null, mode: "deplacer" });
    return `<section class="page">
      <h1 class="titre-page">Ajouter des données</h1>
      <p class="sous-titre">À ${html(p ? p.nom : "")}. Sosie les range au coffre, puis refait le sosie.</p>
      <div class="formulaire">
        ${blocDonnees(f, "Les nouvelles données", "Un fichier du même nom remplace l’ancien, gardé en archive au coffre.", "ajouter")}
        <div class="validation">
          <button class="bouton discret grand" type="button" data-action="retour-projet">Annuler</button>
          <button class="bouton principal grand" type="button" data-action="ajouter-donnees"${f.elements.length ? "" : " disabled"}>Ajouter</button>
        </div>
      </div>
    </section>`;
  }

  function vueAction() {
    const t = etat.tache;
    if (!t) return vueAccueil();
    const ouvert = t.journalOuvert ?? (t.fini && (t.code !== 0 || t.genre === "etat"));
    return `<section class="page">
      <div class="action-entete">
        <div><h1 class="titre-page">${html(t.titre)}</h1>${t.sousTitre ? `<p class="sous-titre">${html(t.sousTitre)}</p>` : ""}</div>
        <span id="pastille">${pastille(t)}</span>
      </div>
      <div id="suite">${suite(t)}</div>
      <details class="detail" id="detail"${ouvert ? " open" : ""}><summary>Détail technique</summary><div class="journal" id="journal" role="log" aria-live="polite"></div></details>
    </section>`;
  }

  function pastille(t) {
    if (!t.fini) return `<span class="pastille en-cours"><span class="rouage"></span>En cours</span>`;
    if (t.code === 0) return `<span class="pastille reussi">${icone("ok")}Terminé</span>`;
    return `<span class="pastille echec">${icone("bloque")}Échec</span>`;
  }

  const RE_VERDICT = /^\s*(✅|⚠️?|⛔|👁)\s+(.+?)\s+—\s+(.+)$/u;
  function verdicts(texte) {
    const liste = [];
    for (const brute of nettoyerSortie(texte || "").split("\n")) {
      const m = brute.replace(/\u001b\[[0-9;]*m/g, "").match(RE_VERDICT);
      if (!m) continue;
      const statut = m[1].startsWith("✅") ? "ok" : m[1].startsWith("⛔") ? "bloque" : "revoir";
      liste.push({ statut, fichier: m[2], raison: m[3] });
    }
    return liste;
  }

  function listeVerdicts(t) {
    const v = verdicts(t.texte);
    if (!v.length) return "";
    return `<ul class="verdicts">${v.map((x) => `<li class="v-${x.statut}">${icone(x.statut === "ok" ? "ok" : x.statut === "bloque" ? "bloque" : "revoir")}<span class="fichier">${html(x.fichier)}</span><span class="raison">${html(x.raison)}</span></li>`).join("")}</ul>`;
  }

  function carte(classe, titre, texte, boutons, extra = "") {
    return `<div class="suite${classe ? " " + classe : ""}"><h3>${titre}</h3>${extra}${texte ? `<p>${texte}</p>` : ""}<div class="rangee">${boutons}</div></div>`;
  }

  function suite(t) {
    if (!t.fini) return `<div class="progression"><span class="rouage"></span><strong id="etape-courante">${html(t.etape || "Démarrage…")}</strong></div>`;
    const retour = `<button class="bouton discret" type="button" data-action="retour-projet">Revenir au projet</button>`;
    const coffreOuvert = etat.donnees && etat.donnees.coffre && etat.donnees.coffre.existe && !etat.donnees.coffre.ferme;
    if (t.code !== 0) {
      const aide = t.genre === "executer"
        ? "Le détail technique ci-dessous dit pourquoi. L’IA peut lire le journal du script, sans aucune donnée, dans <code>resultats_verifies/</code> : demande-lui de le corriger."
        : "Le détail technique ci-dessous dit pourquoi et quoi faire.";
      return carte("echec", "Ça n’a pas marché", aide, (t.genre === "executer" ? boutonsOutils(true) : "") + retour);
    }
    if (t.genre === "seance") {
      if (!coffreOuvert) return carte("", "Séance terminée", "Le coffre est refermé à clé.", retour);
      return carte("coffre-ouvert", "Le coffre reste ouvert pendant que tu travailles", `${t.outil === "rstudio" ? "RStudio s’ouvre" : `${Explorateur()} s’ouvre`} sur une copie de travail. Garde tes outils d’IA fermés jusqu’à la fin.`, `<button class="bouton ambre" type="button" data-action="refermer">J’ai fini : refermer le coffre à clé</button>`);
    }
    if (t.genre === "nouveau-sans-donnees") {
      if (!coffreOuvert) return carte("", "Projet créé", "Ajoute tes vraies données depuis la page du projet.", retour);
      return carte("coffre-ouvert", "Dépose tes vraies données dans le coffre", `${Explorateur()} s’est ouvert sur le coffre du projet. Glisses-y tes fichiers, puis fabrique le sosie.`, `<button class="bouton principal" type="button" data-action="creer">Fabriquer le sosie</button><button class="bouton" type="button" data-action="refermer">Refermer le coffre</button>`);
    }
    if (t.genre === "executer" || t.genre === "verifier") {
      return carte("", t.genre === "executer" ? "Ton script a tourné sur les vraies données" : "Résultats revérifiés",
        "Les fichiers ✅ sont copiés pour l’IA dans <code>resultats_verifies/</code>. Les autres restent au coffre, visibles par toi seul.",
        `<button class="bouton principal" type="button" data-action="vrais-resultats">Voir les vrais résultats</button><button class="bouton" type="button" data-action="resultats">Résultats pour l’IA</button>${retour}`,
        listeVerdicts(t));
    }
    if (t.genre === "creer" || t.genre === "ajouter" || t.genre === "nouveau") {
      return carte("", "Le sosie est prêt", "Ouvre le projet avec ton outil et ton IA : elle écrira ton code dessus.", boutonsOutils(true) + retour);
    }
    if (t.genre === "exemple") {
      return carte("", "Le projet d’exemple est prêt", "Des données fictives au coffre, leur sosie et un script d’exemple : essaie chaque étape sans risque.", `<button class="bouton principal" type="button" data-action="retour-projet">Voir le projet</button>`);
    }
    if (t.genre === "etat") return carte("", "Vérification terminée", "Le détail est juste en dessous.", retour);
    return carte("", "Terminé", "", retour);
  }

  function vueReglages() {
    const d = etat.donnees || {};
    const c = d.coffre || {};
    return `<section class="page">
      <h1 class="titre-page">Réglages</h1>
      <p class="sous-titre">Sosie ${html(d.version || "")}, sur cet ordinateur.</p>
      <ul class="reglages">
        <li><div><strong>Réparer ou mettre à jour Sosie</strong><span>Télécharge la dernière version et vérifie tout sur des données fictives${surWindows() ? "" : ", dans le Terminal"}. Sosie se rouvre ensuite.</span></div><button class="bouton" type="button" data-action="reparer">Mettre à jour</button></li>
        ${surWindows() ? "" : `<li><div><strong>Exclure le coffre de Spotlight</strong><span>À faire une fois : la recherche de macOS ne répertorie plus les noms de tes fichiers de vraies données.</span></div><button class="bouton" type="button" data-action="spotlight">Exclure…</button></li>`}
        <li><div><strong>Dossier des nouveaux projets</strong><span><code>${html(d.dossier_projets || "")}</code></span></div><button class="bouton" type="button" data-action="changer-dossier-defaut">Changer…</button></li>
        <li><div><strong>Le coffre</strong><span><code>${html(c.chemin || "")}</code></span></div></li>
        <li><div><strong>Mode d’emploi</strong><span>Le guide complet, pas à pas.</span></div><button class="bouton" type="button" data-action="mode-emploi">Ouvrir</button></li>
      </ul>
    </section>`;
  }

  function vueInfo() {
    const i = etat.info || {};
    return `<section class="page">
      <h1 class="titre-page">${html(i.titre)}</h1>
      ${i.sousTitre ? `<p class="sous-titre">${i.sousTitre}</p>` : ""}
      <div class="suite${i.ambre ? " coffre-ouvert" : ""}">${i.corps || ""}<div class="rangee">${i.boutons || ""}</div></div>
    </section>`;
  }

  function classeLigne(brute) {
    const texte = brute.replace(/\u001b\[[0-9;]*m/g, "");
    const t = texte.trimStart();
    if (/^\u001b\[1m/.test(brute) || /^={3,}/.test(t)) return ["titre", texte.replace(/^=+\s*|\s*=+$/g, "")];
    if (t.startsWith("✓") || t.startsWith("✅")) return ["ok", texte];
    if (t.startsWith("⚠")) return ["alerte", texte];
    if (t.startsWith("✗") || t.startsWith("⛔")) return ["erreur", texte];
    if (t.startsWith("▶")) return ["etape-j", texte];
    if (t.startsWith("RESULTAT ")) return ["doux", texte];
    return ["", texte];
  }

  function nettoyerSortie(texte) {
    return texte.replace(/\u001b\][^\u0007]*\u0007/g, "").replace(/\r\n/g, "\n").replace(/\r/g, "\n");
  }

  function etapeCourante(texte) {
    let derniere = "";
    for (const l of nettoyerSortie(texte).split("\n")) {
      const [classe, propre] = classeLigne(l);
      if (classe === "titre" && propre.trim()) derniere = propre.trim();
    }
    return derniere;
  }

  function ajouterJournal(texte) {
    const zone = $("#journal");
    if (!zone) return;
    const enBas = zone.scrollHeight - zone.scrollTop - zone.clientHeight < 40;
    const attente = zone.querySelector(".attente");
    if (attente) attente.remove();
    const fragment = document.createDocumentFragment();
    const lignes = nettoyerSortie(texte).split("\n");
    if (lignes.length && lignes[lignes.length - 1] === "") lignes.pop();
    for (const l of lignes) {
      const [classe, propre] = classeLigne(l);
      const s = document.createElement("span");
      s.className = "l" + (classe ? " " + classe : "");
      s.textContent = propre || " ";
      fragment.appendChild(s);
    }
    zone.appendChild(fragment);
    if (enBas) zone.scrollTop = zone.scrollHeight;
  }

  function majJournalComplet() {
    const zone = $("#journal");
    if (!zone || !etat.tache) return;
    zone.innerHTML = "";
    if (etat.tache.texte) ajouterJournal(etat.tache.texte);
    else zone.innerHTML = `<span class="l attente">Démarrage…</span>`;
  }

  function majFinAction() {
    if (etat.vue !== "action") return;
    const t = etat.tache;
    const p = $("#pastille");
    if (p) p.innerHTML = pastille(t);
    const s = $("#suite");
    if (s) {
      s.innerHTML = suite(t);
      soignerTypographie(s);
    }
    const detail = $("#detail");
    if (detail && t.fini && t.journalOuvert === undefined && (t.code !== 0 || t.genre === "etat")) detail.open = true;
  }

  async function lancerTache({ titre, sousTitre, liste, genre, outil }) {
    if (etat.tache && !etat.tache.fini) {
      afficher("action");
      return;
    }
    const t = { titre, sousTitre, liste, genre, outil, texte: "", etape: "", position: 0, fini: false, code: null };
    etat.tache = t;
    afficher("action");
    try {
      t.id = await pont.appeler("tache", { liste });
    } catch (e) {
      t.fini = true;
      t.code = -1;
      t.texte = `✗ ${e.message}\n`;
      majJournalComplet();
      majFinAction();
      return;
    }
    while (!t.fini) {
      let r;
      try {
        r = await pont.appeler("suivre", { tache: t.id, position: t.position });
      } catch (e) {
        t.texte += `✗ ${e.message}\n`;
        t.fini = true;
        t.code = -1;
        break;
      }
      if (r && r.texte) {
        t.texte += r.texte;
        t.etape = etapeCourante(t.texte) || t.etape;
        if (etat.tache === t && etat.vue === "action") {
          ajouterJournal(r.texte);
          const e = $("#etape-courante");
          if (e && t.etape) e.textContent = t.etape;
        }
      }
      if (r) t.position = r.position;
      if (r && r.fini) {
        t.fini = true;
        t.code = Number(r.code);
      } else {
        await pause(Demo.actif ? 120 : 300);
      }
    }
    await rafraichir(false);
    if (etat.vue === "action" && etat.tache === t) majFinAction();
  }

  async function choisirFichiers(invite, depart, multiple = true) {
    if (Essai.actif) return Essai.fichiers.shift() || [];
    const r = await pont.appeler("choisir-fichiers", { invite, multiple, depart: depart || "" });
    return Array.isArray(r) ? r.filter(Boolean) : [];
  }

  async function choisirDossier(invite, depart) {
    if (Essai.actif) return Essai.dossiers.shift() || "";
    const r = await pont.appeler("choisir-dossier", { invite, depart: depart || "" });
    return typeof r === "string" ? r : "";
  }

  function infoCoffreOuvert(titre, corps) {
    etat.info = {
      titre,
      ambre: true,
      corps,
      boutons: `<button class="bouton ambre" type="button" data-action="refermer">Refermer le coffre à clé</button><button class="bouton discret" type="button" data-action="retour-projet">Revenir au projet</button>`,
    };
    afficher("info");
  }

  function infoConfirmation(titre, phrase, action, libelle) {
    etat.info = {
      titre,
      corps: `<h3>${phrase}</h3><p>Tant que le coffre est ouvert, les programmes lancés avec ton compte, IA comprises, peuvent lire les vraies données. Ferme d’abord tes outils d’IA.</p>`,
      boutons: `<button class="bouton prudence" type="button" data-action="${action}">${libelle}</button><button class="bouton discret" type="button" data-action="retour-projet">Annuler</button>`,
    };
    afficher("info");
  }

  function proposerNom(f, chemin) {
    if (etat.vue !== "nouveau" || (f.nom && !f.nomAuto)) return;
    f.nom = nettoyerNom(sansExtension(nomFichier(chemin)));
    f.nomAuto = true;
  }

  async function creerProjet(sansDonnees) {
    const f = etat.formulaire;
    const nom = nettoyerNom(f.nom);
    if (!nom || !f.dossier) return;
    await commande("memoriser-dossier", f.dossier);
    etat.projet = f.dossier + sep() + nom;
    etat.formulaire = null;
    const elements = sansDonnees ? [] : f.elements;
    await lancerTache({
      titre: `Nouveau projet ${nom}`,
      sousTitre: elements.length ? "Rangement des vraies données au coffre, puis fabrication du sosie" : "Création du dossier et de sa part du coffre",
      liste: ["nouveau", nom, f.dossier, f.mode, ...elements],
      genre: elements.length ? "nouveau" : "nouveau-sans-donnees",
    });
  }

  const actions = {
    projet(b) {
      etat.projet = b.dataset.racine;
      afficher("projet");
    },
    nouveau() {
      etat.formulaire = formulaireVide();
      afficher("nouveau");
    },
    annuler() {
      etat.formulaire = null;
      afficher(projetActif() ? "projet" : "accueil");
    },
    "retour-projet"() {
      etat.formulaire = null;
      afficher(projetActif() ? "projet" : "accueil");
    },
    "voir-tache"() {
      afficher("action");
    },
    reglages() {
      afficher("reglages");
    },
    async "mode-emploi"() {
      await commande("mode-emploi");
    },
    async exemple() {
      const existant = projetNomme("EXEMPLE_SOSIE");
      if (existant && existant.existe) {
        etat.projet = existant.racine;
        afficher("projet");
        return;
      }
      const d = etat.donnees || {};
      await lancerTache({ titre: "Projet d’exemple", sousTitre: "Des données entièrement fictives, pour tout essayer sans risque", liste: ["exemple", d.dossier_projets || ""], genre: "exemple" });
      const p = projetNomme("EXEMPLE_SOSIE");
      if (p) {
        etat.projet = p.racine;
        dessinerCoffre();
      }
    },
    async refermer() {
      await commande("fermer-coffre");
      await rafraichir(false);
      if (etat.vue === "info") afficher(projetActif() ? "projet" : "accueil");
      else if (etat.vue === "action") majFinAction();
    },
    async vscode() {
      const p = projetActif();
      if (p) await commande("ouvrir-vscode", p.racine);
    },
    async montrer(b) {
      await commande("montrer", b.dataset.chemin);
    },
    async "dossier-projet"() {
      const p = projetActif();
      if (p) await commande("montrer", p.racine);
    },
    async "rstudio-projet"() {
      const p = projetActif();
      if (p) await commande("ouvrir-rstudio", p.racine);
    },
    travailler() {
      if (projetActif()) afficher("vraies");
    },
    async recuperer() {
      const p = projetActif();
      if (!p) return;
      const dossier = await choisirDossier("Où mettre la copie de tes vraies données ? Choisis un dossier hors du projet.", "");
      if (!dossier) return;
      const sortie = String(await commande("exporter-donnees", p.racine, dossier.replace(/[\\/]+$/, "")) || "").trim();
      const cible = sortie.split(/\r?\n/).pop();
      await rafraichir(false);
      etat.info = {
        titre: "Une copie est sortie du coffre",
        chemin: cible,
        corps: `<h3>Tes vraies données sont ici</h3><p><code>${html(cible)}</code></p><p>${Explorateur()} vient de s’ouvrir dessus. Cette copie n’est plus protégée : garde-la hors du projet et loin de tes outils d’IA, et supprime-la quand tu n’en as plus besoin.</p>`,
        boutons: `<button class="bouton" type="button" data-action="retour-projet">Revenir au projet</button>`,
      };
      afficher("info");
    },
    async resultats() {
      const p = projetActif();
      if (p) await commande("montrer-resultats", p.racine);
    },
    copier(b) {
      const texte = b.dataset.texte || "";
      const zone = document.createElement("textarea");
      zone.value = texte;
      zone.setAttribute("readonly", "");
      zone.style.cssText = "position:fixed;top:0;left:0;opacity:0;-webkit-user-select:text;user-select:text";
      document.body.appendChild(zone);
      zone.select();
      let fait = false;
      try { fait = document.execCommand("copy"); } catch (e) { fait = false; }
      zone.remove();
      if (!fait && navigator.clipboard) navigator.clipboard.writeText(texte).catch(() => {});
      b.textContent = "Copié";
      setTimeout(() => { b.textContent = "Copier"; }, 1600);
    },
    async creer() {
      const p = projetActif();
      if (!p) return;
      await lancerTache({ titre: "Fabrication du sosie", sousTitre: p.nom, liste: ["creer", p.racine], genre: "creer" });
    },
    async verifier() {
      const p = projetActif();
      if (!p) return;
      await lancerTache({ titre: "Vérification des résultats", sousTitre: p.nom, liste: ["verifier", p.racine], genre: "verifier" });
    },
    async "etat-projet"() {
      const p = projetActif();
      if (!p) return;
      await lancerTache({ titre: "Vérification de la protection", sousTitre: p.nom, liste: ["etat", p.racine], genre: "etat" });
    },
    async executer() {
      const p = projetActif();
      if (!p) return;
      const choix = await choisirFichiers("Choisis le script à lancer sur les vraies données (R, Python, Quarto…) :", p.racine + sep() + "scripts", false);
      if (!choix.length) return;
      await lancerTache({ titre: nomFichier(choix[0]), sousTitre: `Sur les vraies données de ${p.nom}`, liste: ["executer", p.racine, choix[0]], genre: "executer" });
    },
    async seance(b) {
      const p = projetActif();
      if (!p) return;
      const outil = b.dataset.outil;
      await lancerTache({ titre: "Séance sur les vraies données", sousTitre: `${p.nom}, sans IA`, liste: ["seance", p.racine, outil], genre: "seance", outil });
    },
    ajouter() {
      etat.formulaire = { elements: [], genre: null, mode: "deplacer" };
      afficher("ajouter");
    },
    async "choisir-fichiers"() {
      const f = etat.formulaire;
      const choix = await choisirFichiers("Choisis le ou les fichiers de vraies données :");
      if (!choix.length) return;
      Object.assign(f, { elements: choix, genre: "fichiers" });
      proposerNom(f, choix[0]);
      afficher(etat.vue);
    },
    async "choisir-dossier-donnees"() {
      const f = etat.formulaire;
      const choix = await choisirDossier("Choisis le dossier de tes vraies données :");
      if (!choix) return;
      Object.assign(f, { elements: [choix], genre: "dossier" });
      proposerNom(f, choix);
      afficher(etat.vue);
    },
    mode(b) {
      etat.formulaire.mode = b.dataset.mode;
      afficher(etat.vue);
    },
    async "changer-dossier"() {
      const f = etat.formulaire;
      const choix = await choisirDossier("Dans quel dossier créer le projet ?", f.dossier);
      if (!choix) return;
      f.dossier = choix.replace(/[\\/]+$/, "");
      afficher("nouveau");
    },
    async "changer-dossier-defaut"() {
      const d = etat.donnees || {};
      const choix = await choisirDossier("Où créer les nouveaux projets ?", d.dossier_projets);
      if (!choix) return;
      await commande("memoriser-dossier", choix.replace(/[\\/]+$/, ""));
      await rafraichir(false);
      afficher("reglages");
    },
    async "creer-projet"() {
      await creerProjet(false);
    },
    async "creer-sans-donnees"() {
      await creerProjet(true);
    },
    async "ajouter-donnees"() {
      const p = projetActif();
      const f = etat.formulaire;
      if (!p || !f.elements.length) return;
      etat.formulaire = null;
      await lancerTache({ titre: "Ajout de vraies données", sousTitre: p.nom, liste: ["ajouter", p.racine, f.mode, ...f.elements], genre: "ajouter" });
    },
    async deposer() {
      const p = projetActif();
      if (!p) return;
      etat.formulaire = null;
      await commande("ouvrir-donnees", p.racine);
      await rafraichir(false);
      etat.info = {
        titre: "Dépose tes vraies données dans le coffre",
        ambre: true,
        corps: `<h3>Le coffre est ouvert</h3><p>${Explorateur()} s’est ouvert sur les vraies données de ${html(p.nom)}. Glisses-y tes fichiers, puis refais le sosie : le coffre se refermera à clé.</p>`,
        boutons: `<button class="bouton principal" type="button" data-action="creer">Refaire le sosie</button><button class="bouton" type="button" data-action="refermer">Refermer le coffre</button>`,
      };
      afficher("info");
    },
    "ouvrir-coffre"() {
      const p = projetActif();
      if (!p) return;
      infoConfirmation("Ouvrir le coffre du projet", `Les vraies données de ${html(p.nom)} vont s’afficher dans ${explorateur()}`, "confirmer-ouvrir-coffre", "Ouvrir le coffre");
    },
    async "confirmer-ouvrir-coffre"() {
      const p = projetActif();
      if (!p) return;
      await commande("ouvrir-coffre", p.racine);
      await rafraichir(false);
      infoCoffreOuvert("Le coffre est ouvert", `<h3>Quand tu as fini, referme-le</h3><p>${Explorateur()} montre les vraies données de ${html(p.nom)}.</p>`);
    },
    "vrais-resultats"() {
      const p = projetActif();
      if (!p) return;
      infoConfirmation("Voir les vrais résultats", `Les résultats de ton dernier lancement vont s’afficher dans ${explorateur()}`, "confirmer-vrais-resultats", "Les afficher");
    },
    async "confirmer-vrais-resultats"() {
      const p = projetActif();
      if (!p) return;
      await commande("ouvrir-resultats-reels", p.racine);
      await rafraichir(false);
      infoCoffreOuvert("Le coffre est ouvert", `<h3>Quand tu as fini, referme-le</h3><p>${Explorateur()} montre les vrais résultats de ${html(p.nom)}. Ils sont à toi : ne les montre pas à une IA.</p>`);
    },
    async spotlight() {
      await commande("spotlight-ouvrir");
      await rafraichir(false);
      etat.info = {
        titre: "Exclure le coffre de Spotlight",
        sousTitre: "Le coffre reste ouvert le temps du réglage : macOS refuse d’ajouter un dossier fermé à clé.",
        ambre: true,
        corps: `<h3>Dans Réglages Système, page Spotlight</h3><ol><li>Clique sur « Recherche et confidentialité… », en bas de la page.</li><li>Clique sur +, appuie sur ⇧⌘H, puis sélectionne le dossier Coffre, sans l’ouvrir.</li><li>Clique sur « Choisir », puis sur « Terminé ».</li></ol>`,
        boutons: `<button class="bouton ambre" type="button" data-action="refermer">C’est fait : refermer le coffre</button>`,
      };
      afficher("info");
    },
    async reparer() {
      await pont.appeler("terminal", { liste: ["reparer"], rouvrir: true });
    },
  };

  document.addEventListener("click", async (e) => {
    const b = e.target.closest("[data-action]");
    if (!b || b.disabled) return;
    const nom = b.dataset.action;
    const action = actions[nom];
    if (!action) return;
    e.preventDefault();
    etat.essayees.add(nom);
    etat.occupe += 1;
    try {
      await action(b);
    } catch (err) {
      etat.derniereErreur = err.message;
      etat.info = { titre: "Un problème est survenu", corps: `<p>${html(err.message)}</p>`, boutons: `<button class="bouton" type="button" data-action="retour-projet">Revenir</button>` };
      afficher("info");
    } finally {
      etat.occupe -= 1;
    }
  });

  document.addEventListener("input", (e) => {
    if (e.target.id !== "nom-projet" || !etat.formulaire) return;
    const f = etat.formulaire;
    f.nom = e.target.value;
    f.nomAuto = false;
    const propre = nettoyerNom(f.nom);
    const apercu = $("#apercu-nom");
    if (apercu) apercu.innerHTML = propre && propre !== f.nom.trim() ? `Le dossier s’appellera <code>${html(propre)}</code>` : "";
    const valeur = contenu.querySelector(".ligne-choix .valeur");
    if (valeur) valeur.textContent = cheminProjet(f);
    const creer = contenu.querySelector("[data-action='creer-projet']");
    if (creer) creer.disabled = !(propre && f.dossier && f.elements.length);
    const vide = contenu.querySelector("[data-action='creer-sans-donnees']");
    if (vide) vide.disabled = !propre;
  });

  document.addEventListener("toggle", (e) => {
    if (e.target.id === "detail" && etat.tache) etat.tache.journalOuvert = e.target.open;
  }, true);

  document.addEventListener("keydown", (e) => {
    if (e.key === "F5" || ((e.metaKey || e.ctrlKey) && String(e.key).toLowerCase() === "r")) e.preventDefault();
    if (e.key === "Escape" && ["nouveau", "ajouter", "info", "vraies"].includes(etat.vue)) actions["retour-projet"]();
    if (e.key === "Enter" && e.target.id === "nom-projet") {
      const b = contenu.querySelector("[data-action='creer-projet']");
      if (b && !b.disabled) b.click();
    }
  });

  document.addEventListener("contextmenu", (e) => {
    const champ = e.target.closest && e.target.closest("input, textarea");
    const choisi = String(window.getSelection ? window.getSelection() : "").trim();
    if (!champ && !choisi) e.preventDefault();
  });

  async function parcours() {
    const faits = [];
    const attendre = async (condition, quoi, limite = 900000) => {
      const debut = Date.now();
      while (!condition()) {
        if (Date.now() - debut > limite) throw new Error(`délai dépassé : ${quoi}`);
        await pause(150);
      }
    };
    const exiger = (condition, message) => {
      if (!condition) throw new Error(message);
    };
    const bouton = (selecteur) => {
      const b = document.querySelector(selecteur);
      exiger(b, `bouton introuvable : ${selecteur}`);
      exiger(!b.disabled, `bouton désactivé : ${selecteur}`);
      return b;
    };
    const resume = (texte) => nettoyerSortie(texte || "").replace(/\u001b\[[0-9;]*m/g, "").trim().split("\n").slice(-6).join(" | ");
    const cliquer = async (selecteur) => {
      const b = bouton(selecteur);
      const avant = etat.tache;
      etat.derniereErreur = null;
      b.click();
      await pause(60);
      await attendre(() => etat.occupe === 0, selecteur);
      exiger(!etat.derniereErreur, etat.derniereErreur);
      const t = etat.tache;
      if (t && t !== avant) {
        exiger(t.fini, "action inachevée");
        exiger(t.code === 0, `échec (${t.code}) : ${resume(t.texte)}`);
      }
    };
    const saisirNom = (nom) => {
      const champ = $("#nom-projet");
      exiger(champ, "champ du nom introuvable");
      champ.value = nom;
      champ.dispatchEvent(new Event("input", { bubbles: true }));
    };
    const ferme = () => !!(etat.donnees && etat.donnees.coffre && etat.donnees.coffre.ferme);
    const etape = async (nom, f) => {
      try {
        await f();
        faits.push(nom);
      } catch (e) {
        throw new Error(`${nom} : ${e.message}`);
      }
    };
    const exemple = () => projetNomme("EXEMPLE_SOSIE");
    const s = sep();

    Essai.actif = true;
    await rafraichir(false);
    afficher(projetActif() ? "projet" : "accueil");

    await etape("exemple", async () => {
      exiger(!exemple(), "un projet d’exemple existe déjà");
      etat.derniereErreur = null;
      bouton('.liens-coffre [data-action="exemple"]').click();
      await attendre(() => etat.tache && etat.tache.genre === "exemple", "démarrage de l’exemple");
      bouton('.liens-coffre [data-action="reglages"]').click();
      await attendre(() => etat.vue === "reglages", "réglages pendant l’action");
      await pause(60);
      bouton('[data-action="voir-tache"]').click();
      exiger(etat.vue === "action", "retour à l’action en cours impossible");
      await attendre(() => etat.occupe === 0, "fin de l’exemple");
      exiger(!etat.derniereErreur, etat.derniereErreur);
      exiger(etat.tache.code === 0, `échec (${etat.tache.code}) : ${resume(etat.tache.texte)}`);
      const p = exemple();
      exiger(p && p.sosie_le && p.fichiers_reels >= 1 && p.scripts >= 1, "projet d’exemple incomplet");
      exiger(ferme(), "coffre resté ouvert");
      await cliquer('#suite [data-action="retour-projet"]');
      exiger(etat.vue === "projet" && projetActif() && projetActif().nom === "EXEMPLE_SOSIE", "page du projet d’exemple absente");
    });
    await etape("lancer un script", async () => {
      Essai.fichiers.push([exemple().racine + s + "scripts" + s + "exemple.py"]);
      await cliquer('[data-action="executer"]');
      exiger(verdicts(etat.tache.texte).some((v) => v.statut === "ok"), "aucun résultat partageable");
      exiger(contenu.querySelector(".verdicts"), "résultats non affichés");
      exiger(exemple().executions >= 1, "lancement non enregistré");
      exiger(ferme(), "coffre resté ouvert");
    });
    await etape("vrais résultats", async () => {
      await cliquer('#suite [data-action="vrais-resultats"]');
      await cliquer('[data-action="confirmer-vrais-resultats"]');
      exiger(!ferme(), "coffre non ouvert");
      await cliquer('#contenu [data-action="refermer"]');
      exiger(ferme() && etat.vue === "projet", "coffre non refermé");
    });
    await etape("résultats pour l’IA", async () => {
      await cliquer('.montrer-ia [data-action="resultats"]');
    });
    await etape("revérifier", async () => {
      await cliquer('.pied-projet [data-action="verifier"]');
      await cliquer('#suite [data-action="retour-projet"]');
    });
    await etape("refaire le sosie", async () => {
      await cliquer('.etape [data-action="creer"]');
      exiger(ferme(), "coffre resté ouvert");
      await cliquer('#suite [data-action="retour-projet"]');
    });
    await etape("protection", async () => {
      await cliquer('[data-action="etat-projet"]');
      await cliquer('#suite [data-action="retour-projet"]');
    });
    await etape("séance sans IA", async () => {
      await cliquer('.etape [data-action="travailler"]');
      exiger(etat.vue === "vraies", "page des vraies données absente");
      await cliquer('#contenu [data-action="retour-projet"]');
      exiger(etat.vue === "projet", "annulation impossible");
      await cliquer('.etape [data-action="travailler"]');
      await cliquer('[data-action="seance"][data-outil="dossier"]');
      exiger(!ferme(), "coffre fermé pendant la séance");
      await cliquer('#suite [data-action="refermer"]');
      exiger(ferme(), "coffre non refermé après la séance");
      await cliquer('#suite [data-action="retour-projet"]');
    });
    await etape("copie hors du coffre", async () => {
      await cliquer('.etape [data-action="travailler"]');
      Essai.dossiers.push(projetActif().racine);
      etat.derniereErreur = null;
      bouton('[data-action="recuperer"]').click();
      await pause(60);
      await attendre(() => etat.occupe === 0, "copie dans le projet");
      exiger(/hors du projet/.test(etat.derniereErreur || ""), "copie dans le projet acceptée");
      await rafraichir(false);
      exiger(ferme(), "coffre resté ouvert après le refus");
      await cliquer('#contenu [data-action="retour-projet"]');
      await cliquer('.etape [data-action="travailler"]');
      Essai.dossiers.push(etat.donnees.dossier_projets);
      await cliquer('[data-action="recuperer"]');
      exiger(etat.vue === "info" && /vraies données/.test(etat.info.chemin || ""), "copie non faite");
      exiger(ferme(), "coffre resté ouvert après la copie");
      await cliquer('#contenu [data-action="retour-projet"]');
    });
    await etape("ouvrir le coffre", async () => {
      await cliquer('[data-action="ouvrir-coffre"]');
      await cliquer('[data-action="confirmer-ouvrir-coffre"]');
      exiger(!ferme(), "coffre non ouvert");
      await cliquer('.carte-coffre [data-action="refermer"]');
      exiger(ferme() && etat.vue === "projet", "coffre non refermé");
    });
    await etape("ouvrir le code", async () => {
      if (etat.donnees.vscode) await cliquer('.etape [data-action="vscode"]');
      if (etat.donnees.rstudio) await cliquer('.etape [data-action="rstudio-projet"]');
      await cliquer('.etape [data-action="dossier-projet"]');
      await cliquer('#contenu [data-action="montrer"]');
    });
    await etape("nouveau projet", async () => {
      const ex = exemple();
      await cliquer('.coffre-bas [data-action="nouveau"]');
      Essai.dossiers.push(ex.racine + s + "donnees");
      await cliquer('[data-action="choisir-dossier-donnees"]');
      exiger(etat.formulaire.genre === "dossier", "dossier non choisi");
      Essai.fichiers.push([ex.racine + s + "donnees" + s + "patients.csv"]);
      await cliquer('[data-action="choisir-fichiers"]');
      exiger(etat.formulaire.nom === "patients", "nom non proposé");
      await cliquer('[data-action="mode"][data-mode="copier"]');
      Essai.dossiers.push(etat.formulaire.dossier);
      await cliquer('[data-action="changer-dossier"]');
      saisirNom("ESSAI_FENETRE");
      await cliquer('[data-action="creer-projet"]');
      const p = projetNomme("ESSAI_FENETRE");
      exiger(p && p.fichiers_reels >= 1 && p.sosie_le, "nouveau projet incomplet");
      exiger(ferme(), "coffre resté ouvert");
      await cliquer('#suite [data-action="retour-projet"]');
      exiger(projetActif() && projetActif().nom === "ESSAI_FENETRE", "nouveau projet non affiché");
    });
    await etape("copier la consigne", async () => {
      await cliquer('[data-action="copier"]');
    });
    await etape("ajouter des données", async () => {
      await cliquer('[data-action="ajouter"]');
      Essai.fichiers.push([exemple().racine + s + "donnees" + s + "visites.xlsx"]);
      await cliquer('[data-action="choisir-fichiers"]');
      await cliquer('[data-action="mode"][data-mode="copier"]');
      await cliquer('[data-action="ajouter-donnees"]');
      exiger(projetNomme("ESSAI_FENETRE").fichiers_reels >= 2, "données non ajoutées");
      exiger(ferme(), "coffre resté ouvert");
      await cliquer('#suite [data-action="retour-projet"]');
    });
    await etape("déposer soi-même", async () => {
      await cliquer('[data-action="ajouter"]');
      await cliquer('[data-action="deposer"]');
      exiger(!ferme(), "coffre non ouvert");
      await cliquer('#contenu [data-action="refermer"]');
      exiger(ferme(), "coffre non refermé");
    });
    await etape("annuler", async () => {
      await cliquer('[data-action="ajouter"]');
      await cliquer('#contenu [data-action="retour-projet"]');
      await cliquer('.coffre-bas [data-action="nouveau"]');
      await cliquer('[data-action="annuler"]');
      exiger(etat.vue === "projet", "retour au projet impossible");
    });
    await etape("projet sans données", async () => {
      await cliquer('.coffre-bas [data-action="nouveau"]');
      saisirNom("ESSAI_SANS_DONNEES");
      await cliquer('[data-action="creer-sans-donnees"]');
      exiger(!ferme(), "coffre non ouvert pour le dépôt");
      exiger(projetNomme("ESSAI_SANS_DONNEES"), "projet sans données absent");
      await cliquer('#suite [data-action="refermer"]');
      exiger(ferme(), "coffre non refermé");
    });
    await etape("réglages", async () => {
      await cliquer('.liens-coffre [data-action="reglages"]');
      const avant = etat.donnees.dossier_projets;
      Essai.dossiers.push(avant);
      await cliquer('[data-action="changer-dossier-defaut"]');
      exiger(cleChemin(etat.donnees.dossier_projets) === cleChemin(avant), "dossier des projets non mémorisé");
      if (!surWindows()) {
        await cliquer('[data-action="spotlight"]');
        exiger(!ferme(), "coffre non ouvert pour Spotlight");
        await cliquer('#contenu [data-action="refermer"]');
        exiger(ferme(), "coffre non refermé");
        await cliquer('.liens-coffre [data-action="reglages"]');
      }
      await cliquer('#contenu [data-action="mode-emploi"]');
    });
    await etape("projet d’exemple", async () => {
      await cliquer('.liens-coffre [data-action="exemple"]');
      exiger(etat.vue === "projet" && projetActif().nom === "EXEMPLE_SOSIE", "projet d’exemple non affiché");
      await cliquer(`.projets [data-racine="${CSS.escape(projetNomme("ESSAI_FENETRE").racine)}"]`);
      await cliquer(`.projets [data-racine="${CSS.escape(exemple().racine)}"]`);
    });
    const permises = ["reparer"].concat(surWindows() ? ["spotlight"] : [], etat.donnees.vscode ? [] : ["vscode"], etat.donnees.rstudio ? [] : ["rstudio-projet"]);
    const jamais = Object.keys(actions).filter((a) => !etat.essayees.has(a) && !permises.includes(a));
    exiger(!jamais.length, `boutons jamais essayés : ${jamais.join(", ")}`);
    exiger(ferme(), "coffre resté ouvert à la fin");
    Essai.actif = false;
    return `parcours=ok etapes=${faits.length}`;
  }

  window.sosieEssai = async () => {
    const resultats = [];
    const brut = await pont.appeler("etat");
    const d = typeof brut === "string" ? JSON.parse(brut) : brut;
    resultats.push("etat=" + (d && d.version ? "ok" : "NON"));
    const id = await pont.appeler("tache", { liste: ["version"] });
    let r = { fini: false };
    let texte = "";
    for (let i = 0; i < 100 && !r.fini; i++) {
      r = await pont.appeler("suivre", { tache: id, position: r.position || 0 });
      texte += r.texte || "";
      if (!r.fini) await pause(200);
    }
    resultats.push("tache=" + (r.fini && Number(r.code) === 0 && texte.trim().endsWith(d.version) ? "ok" : "NON"));
    if (document.fonts) await document.fonts.ready;
    resultats.push("polices=" + (document.fonts && document.fonts.check("700 38px 'EB Garamond'") ? "ok" : "NON"));
    try {
      resultats.push(await parcours());
    } catch (e) {
      resultats.push(`parcours=NON (${e.message})`);
    }
    return resultats.join(" ");
  };

  async function demarrer() {
    if (Demo.actif) document.body.classList.add("mode-demo");
    afficher("chargement");
    await rafraichir(true);
    if (!etat.donnees || !etat.donnees.version || etat.donnees.version === "absent") {
      afficher("absent");
    } else {
      afficher(etat.projet ? "projet" : "accueil");
    }
    let mode = "";
    try {
      mode = await pont.appeler("pret");
    } catch (e) {
      mode = "";
    }
    if (mode === "essai") {
      let resultat;
      try {
        resultat = await window.sosieEssai();
      } catch (e) {
        resultat = "erreur=" + e.message;
      }
      await pont.appeler("resultat-essai", { texte: resultat });
    }
  }

  demarrer();
})();
