"use strict";
(() => {
  const $ = (s, r = document) => r.querySelector(s);
  const contenu = $("#contenu");
  const html = (t) => String(t ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;", "'": "&#39;" }[c]));
  const icone = (nom) => `<svg aria-hidden="true"><use href="#i-${nom}"/></svg>`;
  const pause = (ms) => new Promise((r) => setTimeout(r, ms));
  const nomFichier = (chemin) => String(chemin || "").replace(/[\\/]+$/, "").split(/[\\/]/).pop();
  const parent = (chemin) => String(chemin || "").replace(/[\\/]+$/, "").replace(/[\\/][^\\/]*$/, "");

  const etat = { donnees: null, vue: "chargement", projet: null, tache: null, formulaire: null, info: null, erreur: null };

  const Demo = (() => {
    const params = new URLSearchParams(location.search);
    const variante = params.get("demo") || "";
    const ilYa = (h) => new Date(Date.now() - h * 3600e3).toISOString().slice(0, 19);
    const donnees = {
      plateforme: "mac",
      version: "1.5.0",
      rstudio: true,
      vscode: true,
      dossier_projets: "/Users/camille/Documents/Projets sosie",
      dossier_memorise: true,
      coffre: { chemin: "/Users/camille/Coffre", existe: true, ferme: variante !== "ouvert" },
      projets: variante === "vide" ? [] : [
        { nom: "COHORTE_SOMMEIL", racine: "/Users/camille/Documents/Projets sosie/COHORTE_SOMMEIL", existe: true, sosie_le: ilYa(3), derniere_execution: ilYa(1.2), executions: 6, fichiers_reels: 3, scripts: 4 },
        { nom: "ETUDE_HBA1C", racine: "/Users/camille/Documents/Projets sosie/ETUDE_HBA1C", existe: true, sosie_le: ilYa(80), derniere_execution: null, executions: 0, fichiers_reels: 1, scripts: 1 },
        { nom: "EXEMPLE_SOSIE", racine: "/Users/camille/Documents/Projets sosie/EXEMPLE_SOSIE", existe: true, sosie_le: ilYa(400), derniere_execution: ilYa(390), executions: 1, fichiers_reels: 3, scripts: 1 },
      ],
    };
    const journaux = {
      creer: ["\u001b[1mFabrication du sosie de « COHORTE_SOMMEIL »\u001b[0m", "", "▶ Lecture des vraies données (dans le coffre)", "  patients.csv : 412 lignes, 14 colonnes", "  visites.xlsx [Visites] : 1 387 lignes, 9 colonnes", "  doses.parquet : 412 lignes, 2 colonnes", "▶ Fabrication du sosie (graine 7)", "\u001b[32m✓\u001b[0m Identifiants remplacés, liens entre fichiers conservés", "\u001b[32m✓\u001b[0m Dates déplacées, ordre des visites conservé", "\u001b[33m⚠\u001b[0m  2 modalités rares regroupées en MODALITE_RARE (commentaire, centre)", "\u001b[32m✓\u001b[0m Sosie écrit dans donnees/ avec FICHE_SOSIE.md", "\u001b[32m✓\u001b[0m Coffre fermé à clé"],
      executer: ["\u001b[1mExécution de scripts/analyse.R sur les VRAIES données\u001b[0m", "", "▶ Exécution sur les VRAIES données, dans le coffre :", "  /Users/camille/Coffre/COHORTE_SOMMEIL/executions/2026-12-03_14h02-11_analyse", "  Internet est coupé pour le script : aucune connexion hors de ton Mac.", "", "▶ /usr/local/bin/Rscript scripts/analyse.R", "Patients lus : 412", "", "Exécution terminée", "\u001b[32m✓\u001b[0m 3 fichier(s) produit(s) (vraies données, restent dans le coffre)", "", "\u001b[1mVérification avant de montrer quoi que ce soit à l’IA\u001b[0m", "", "Vérification de 2026-12-03_14h02-11_analyse", "  ✅  resultats/tableau1.csv — partageable", "  ⚠️  resultats/effectifs_par_centre.csv — à relire : petits effectifs (3 cases sous 11)", "  ⛔  resultats/liste_patients.csv — bloqué : identifiants des vraies données", "", "\u001b[32m✓\u001b[0m 1 fichier(s) partageable(s) copié(s) pour l’IA dans resultats_verifies/"],
    };
    let taches = {};
    let compteur = 0;
    function appeler(quoi, p) {
      return pause(quoi === "etat" ? 420 : 160).then(() => {
        if (quoi === "etat") return JSON.stringify(donnees);
        if (quoi === "choisir-fichiers") return /script/.test(p.invite) ? ["/Users/camille/Documents/Projets sosie/COHORTE_SOMMEIL/scripts/analyse.R"] : ["/Users/camille/Téléchargements/patients.csv", "/Users/camille/Téléchargements/visites.xlsx"];
        if (quoi === "choisir-dossier") return "/Users/camille/Documents/Recherche";
        if (quoi === "commande") {
          if (p.liste[0] === "fermer-coffre") donnees.coffre.ferme = true;
          if (["ouvrir-coffre", "ouvrir-donnees", "spotlight-ouvrir"].includes(p.liste[0])) donnees.coffre.ferme = false;
          return "";
        }
        if (quoi === "tache") {
          const id = "t" + (++compteur);
          const lignes = journaux[p.liste[0]] || journaux.creer;
          taches[id] = { lignes, i: 0 };
          return id;
        }
        if (quoi === "suivre") {
          const t = taches[p.tache];
          const lot = t.lignes.slice(t.i, t.i + 2);
          t.i += lot.length;
          const fini = t.i >= t.lignes.length;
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
  const commande = (...liste) => pont.appeler("commande", { liste });

  const jour = new Intl.DateTimeFormat("fr-FR", { day: "numeric", month: "long" });
  const jourAnnee = new Intl.DateTimeFormat("fr-FR", { day: "numeric", month: "long", year: "numeric" });
  function quand(iso) {
    if (!iso) return null;
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return null;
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
    if (!c.existe) {
      zone.innerHTML = `<div class="carte-coffre">${icone("cadenas")}<strong>Coffre à créer</strong><span>il le sera au premier projet</span></div>`;
    } else if (c.ferme) {
      zone.innerHTML = `<div class="carte-coffre">${icone("cadenas")}<strong>Coffre fermé à clé</strong><span title="${html(c.chemin)}">${html(abreger(c.chemin))}</span></div>`;
    } else {
      zone.innerHTML = `<div class="carte-coffre ouvert">${icone("cadenas-ouvert")}<strong>Coffre ouvert</strong><span title="${html(c.chemin)}">${html(abreger(c.chemin))}</span><button class="refermer" type="button" data-action="refermer">Refermer à clé</button></div>`;
    }
    const projets = d.projets || [];
    if (!projets.length) {
      liste.innerHTML = `<li><p class="vide">Aucun projet pour l’instant.</p></li>`;
      return;
    }
    liste.innerHTML = projets.map((p) => {
      const choisi = p.racine === etat.projet && etat.vue === "projet";
      const detail = !p.existe ? "dossier introuvable" : p.sosie_le ? `sosie ${quand(p.sosie_le)}` : "sosie à fabriquer";
      return `<li><button type="button" data-action="projet" data-racine="${html(p.racine)}" aria-current="${choisi}"><span class="nom">${html(p.nom)}</span><span class="detail">${html(detail)}</span></button></li>`;
    }).join("");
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
    dessinerCoffre();
    const rendus = { chargement: vueChargement, accueil: vueAccueil, absent: vueAbsent, projet: vueProjet, nouveau: vueNouveau, ajouter: vueAjouter, action: vueAction, reglages: vueReglages, info: vueInfo };
    contenu.innerHTML = (rendus[vue] || vueAccueil)();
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
      <p class="sous-titre">L’installation télécharge Python et les bibliothèques de Sosie (quelques minutes, une connexion Internet suffit), puis vérifie que tout marche sur des données fictives.</p>
      <div class="rangee"><button class="bouton principal grand" type="button" data-action="reparer">Installer Sosie</button></div>
      ${etat.erreur ? `<div class="probleme"><p>${html(etat.erreur)}</p></div>` : ""}
    </section>`;
  }

  function vueAccueil() {
    return `<section class="page accueil">
      <h1 class="titre-page">Travaille avec l’IA, sans jamais lui montrer les vraies données.</h1>
      <p class="sous-titre">Sosie garde tes bases dans un coffre et donne à l’IA un double fictif, de même forme, pour écrire les scripts. Les résultats sont vérifiés avant de lui être montrés.</p>
      <ol class="triptyque">
        <li class="volet volet-coffre">${icone("cadenas")}<strong>Le coffre</strong><span>Tes vraies données, fermées à clé : ni l’IA ni aucun autre programme ne les lit par erreur.</span></li>
        <li class="volet volet-sosie">${icone("double")}<strong>Le sosie</strong><span>Leur double fictif : mêmes fichiers, mêmes colonnes, aucune vraie valeur. L’IA écrit tes scripts dessus.</span></li>
        <li class="volet volet-tampon">${icone("tampon")}<strong>La vérification</strong><span>Les scripts tournent sur les vraies données, Internet coupé ; chaque résultat est contrôlé avant d’être montré.</span></li>
      </ol>
      <div class="rangee">
        <button class="bouton principal grand" type="button" data-action="nouveau">${icone("plus")}Créer mon premier projet</button>
        <button class="bouton grand" type="button" data-action="exemple">Essayer avec des données d’exemple</button>
      </div>
      <p class="note">${icone("bouclier")}Sosie fonctionne entièrement sur cet ordinateur.</p>
    </section>`;
  }

  function vueProjet() {
    const p = projetActif();
    if (!p) return vueAccueil();
    const d = etat.donnees;
    if (!p.existe) {
      return `<section class="page">
        <h1 class="titre-page">${html(p.nom)}</h1>
        <p class="chemin"><span>${html(p.racine)}</span></p>
        <div class="probleme"><p>Le dossier de ce projet est introuvable : il a peut-être été déplacé ou renommé. Ses vraies données sont toujours dans le coffre.</p></div>
      </section>`;
    }
    const sosie = p.sosie_le
      ? `<span class="constat">${icone("double")}Fabriqué ${html(quand(p.sosie_le))}</span>`
      : `<span class="constat attention">${icone("revoir")}Pas encore fabriqué</span>`;
    const reelles = p.fichiers_reels
      ? `<span class="constat">${icone("cadenas")}${html(pluriel(p.fichiers_reels, "fichier ou dossier", "fichiers ou dossiers"))} au coffre</span>`
      : `<span class="constat attention">${icone("revoir")}Aucune vraie donnée pour l’instant</span>`;
    const scripts = p.scripts
      ? `<span class="constat">${icone("code")}${html(pluriel(p.scripts, "script", "scripts"))} dans scripts/</span>`
      : `<span class="constat">${icone("code")}Pas encore de script</span>`;
    const execution = p.derniere_execution
      ? `<span class="constat">${icone("tampon")}Dernière exécution ${html(quand(p.derniere_execution))}</span>`
      : `<span class="constat">${icone("tampon")}Aucune exécution pour l’instant</span>`;
    const rstudio = !!d.rstudio;
    const suivante = !p.fichiers_reels ? 1 : !p.sosie_le ? 2 : !p.executions ? 3 : 4;
    const numero = (n) => n < suivante
      ? `<span class="numero fait" title="Fait">${icone("ok")}</span>`
      : `<span class="numero${n === suivante ? " suivante" : ""}">${n}</span>`;
    const bouton = (n, action, texte, extra = "") => `<button class="bouton${n === suivante ? " principal" : ""}" type="button" data-action="${action}"${extra}>${texte}</button>`;
    return `<section class="page">
      <div class="entete">
        <div>
          <h1 class="titre-page selectionnable">${html(p.nom)}</h1>
          <button class="chemin" type="button" data-action="montrer" data-chemin="${html(p.racine)}" title="Afficher dans ${explorateur()}">${icone("dossier")}<span>${html(abreger(p.racine))}</span></button>
        </div>
      </div>
      <ol class="parcours" aria-label="Le parcours de tes données">
        <li class="etape">
          ${numero(1)}
          <div><h3>Les vraies données</h3><p>Rangées dans le coffre, fermé à clé dès que Sosie a fini de s’en servir.</p>${reelles}</div>
          <div class="actions">${bouton(1, "ajouter", "Ajouter des données…")}</div>
        </li>
        <li class="etape">
          ${numero(2)}
          <div><h3>Le sosie</h3><p>Leur double fictif, dans <code>donnees/</code> : c’est lui que l’IA lit.</p>${sosie}</div>
          <div class="actions">${bouton(2, "creer", p.sosie_le ? "Refaire le sosie" : "Fabriquer le sosie", p.fichiers_reels ? "" : " disabled")}</div>
        </li>
        <li class="etape">
          ${numero(3)}
          <div><h3>Les scripts</h3><p>Écris-les avec l’IA dans VS Code, en les essayant sur le sosie.</p>${scripts}</div>
          <div class="actions">${bouton(3, "vscode", `${icone("code")}Ouvrir dans VS Code`)}</div>
        </li>
        <li class="etape">
          ${numero(4)}
          <div><h3>Les vrais résultats</h3><p>Lance un script sur les vraies données : Sosie vérifie chaque résultat avant que tu le montres à l’IA.</p>${execution}</div>
          <div class="actions">
            ${bouton(4, "executer", "Lancer un script…", p.sosie_le ? "" : " disabled")}
            <button class="bouton" type="button" data-action="verifier"${p.executions ? "" : " disabled"}>Revérifier les résultats</button>
          </div>
        </li>
      </ol>
      <div class="sans-ia">
        ${icone("sans-ia")}
        <h3>Travailler sur les vraies données, sans IA</h3>
        <p>Une copie de travail dans le coffre, à ouvrir avec RStudio, SPSS, Stata, jamovi ou JASP. Ferme d’abord les outils d’IA.</p>
        <div class="rangee">
          ${rstudio ? `<button class="bouton" type="button" data-action="seance" data-outil="rstudio">Ouvrir dans RStudio</button>` : ""}
          <button class="bouton" type="button" data-action="seance" data-outil="dossier">Ouvrir le dossier</button>
        </div>
      </div>
      <div class="pied-projet">
        <button class="bouton discret" type="button" data-action="etat-projet">${icone("bouclier")}État et protection du projet</button>
        <button class="bouton discret" type="button" data-action="resultats">${icone("ok")}Résultats vérifiés</button>
        <button class="bouton discret" type="button" data-action="ouvrir-coffre">${icone("cadenas-ouvert")}Ouvrir le coffre du projet…</button>
      </div>
    </section>`;
  }

  function formulaireVide() {
    const d = etat.donnees || {};
    let dossier = d.dossier_projets || "";
    const projets = d.projets || [];
    if (!d.dossier_memorise && projets.length) dossier = parent(plusRecent(projets).racine) || dossier;
    return { nom: "", dossier, elements: [], genre: null, mode: "deplacer" };
  }

  function blocDonnees(f, titre, aide, contexte) {
    const choix = f.genre === "plus-tard"
      ? `<p class="aide">Tu les déposeras toi-même dans le coffre : ${explorateur()} s’ouvrira sur le bon dossier.</p>`
      : f.elements.length
        ? `<ul class="elements">${f.elements.map((e) => `<li title="${html(e)}">${icone(f.genre === "dossier" ? "dossier" : "fichier")}<span>${html(nomFichier(e))}</span></li>`).join("")}</ul>`
        : "";
    const modes = f.elements.length ? `
      <div class="modes" role="group" aria-label="Déplacer ou copier">
        <button class="mode" type="button" data-action="mode" data-mode="deplacer" aria-pressed="${f.mode === "deplacer"}"><strong>Les déplacer dans le coffre</strong><span>Recommandé : de vraies données ne doivent exister qu’à un seul endroit.</span></button>
        <button class="mode" type="button" data-action="mode" data-mode="copier" aria-pressed="${f.mode === "copier"}"><strong>Les copier</strong><span>L’original reste où il est : pense à le supprimer ensuite.</span></button>
      </div>` : "";
    return `<div class="champ">
      <span class="etiquette">${titre}</span>
      <p class="aide">${aide}</p>
      <div class="segments">
        <button class="bouton" type="button" data-action="choisir-fichiers">${icone("fichier")}Des fichiers…</button>
        <button class="bouton" type="button" data-action="choisir-dossier-donnees">${icone("dossier")}Un dossier…</button>
        ${contexte === "nouveau" ? `<button class="bouton discret" type="button" data-action="plus-tard"${f.genre === "plus-tard" ? " aria-pressed=\"true\"" : ""}>Plus tard</button>` : `<button class="bouton discret" type="button" data-action="deposer">Les déposer moi-même…</button>`}
      </div>
      ${choix}${modes}
    </div>`;
  }

  function vueNouveau() {
    const f = etat.formulaire || (etat.formulaire = formulaireVide());
    const propre = nettoyerNom(f.nom);
    const pret = propre && f.dossier && (f.elements.length || f.genre === "plus-tard");
    return `<section class="page">
      <h1 class="titre-page">Nouveau projet</h1>
      <p class="sous-titre">Un projet, c’est un dossier de travail pour l’IA, avec le sosie, et sa part du coffre pour les vraies données.</p>
      <div class="formulaire">
        <div class="champ">
          <label for="nom-projet">Nom du projet</label>
          <input class="saisie" id="nom-projet" type="text" spellcheck="false" autocomplete="off" placeholder="ETUDE_SOMMEIL" value="${html(f.nom)}" autofocus>
          <p class="apercu-nom" id="apercu-nom">${propre && propre !== f.nom.trim() ? `Le dossier s’appellera <code>${html(propre)}</code>` : ""}</p>
        </div>
        <div class="champ">
          <span class="etiquette">Emplacement</span>
          <p class="aide">Le dossier que tu ouvriras dans VS Code. Il ne contiendra que le sosie, tes scripts et les résultats vérifiés.</p>
          <div class="ligne-choix"><span class="valeur" title="${html(f.dossier)}">${html(abreger(f.dossier))}${propre ? html((surWindows() ? "\\" : "/") + propre) : ""}</span><button class="bouton" type="button" data-action="changer-dossier">Changer…</button></div>
        </div>
        ${blocDonnees(f, "Ses vraies données", "CSV, Excel, SAS, SPSS, Stata, Parquet, R… Elles iront dans le coffre, que tu ne montreras jamais à l’IA.", "nouveau")}
        <div class="validation">
          <button class="bouton discret grand" type="button" data-action="annuler">Annuler</button>
          <button class="bouton principal grand" type="button" data-action="creer-projet"${pret ? "" : " disabled"}>Créer le projet</button>
        </div>
      </div>
    </section>`;
  }

  function vueAjouter() {
    const p = projetActif();
    const f = etat.formulaire || (etat.formulaire = { elements: [], genre: null, mode: "deplacer" });
    return `<section class="page">
      <h1 class="titre-page">Ajouter des données</h1>
      <p class="sous-titre">Au projet ${html(p ? p.nom : "")}. Sosie les range dans le coffre, puis refait le sosie pour que l’IA voie la nouvelle structure.</p>
      <div class="formulaire">
        ${blocDonnees(f, "Les vraies données à ajouter", "Une version plus récente d’un fichier remplace l’ancienne, qui reste archivée dans le coffre.", "ajouter")}
        <div class="validation">
          <button class="bouton discret grand" type="button" data-action="retour-projet">Annuler</button>
          <button class="bouton principal grand" type="button" data-action="ajouter-donnees"${f.elements.length ? "" : " disabled"}>Ajouter et refaire le sosie</button>
        </div>
      </div>
    </section>`;
  }

  function vueAction() {
    const t = etat.tache;
    if (!t) return vueAccueil();
    return `<section class="page">
      <div class="action-entete">
        <div><h1 class="titre-page">${html(t.titre)}</h1>${t.sousTitre ? `<p class="sous-titre">${html(t.sousTitre)}</p>` : ""}</div>
        <span id="pastille">${pastille(t)}</span>
      </div>
      <div class="journal" id="journal" role="log" aria-live="polite"></div>
      <div id="suite">${suite(t)}</div>
    </section>`;
  }

  function pastille(t) {
    if (!t.fini) return `<span class="pastille en-cours"><span class="rouage"></span>En cours</span>`;
    if (t.code === 0) return `<span class="pastille reussi">${icone("ok")}Terminé</span>`;
    return `<span class="pastille echec">${icone("bloque")}Échec</span>`;
  }

  function suite(t) {
    if (!t.fini) return "";
    const fermer = `<button class="bouton discret" type="button" data-action="retour-projet">Revenir au projet</button>`;
    const coffreOuvert = etat.donnees && etat.donnees.coffre && etat.donnees.coffre.existe && !etat.donnees.coffre.ferme;
    if (t.code !== 0) {
      return `<div class="suite"><h3>L’action s’est arrêtée</h3><p>Le journal ci-dessus dit pourquoi et quoi faire. Pour corriger un script avec l’IA sans lui montrer les données, demande-lui de lire le journal copié dans <code>resultats_verifies/</code>.</p><div class="rangee"><button class="bouton" type="button" data-action="vscode">Ouvrir dans VS Code</button>${t.genre === "reparer" ? "" : fermer}</div></div>`;
    }
    if (t.genre === "seance" && coffreOuvert) {
      return `<div class="suite coffre-ouvert"><h3>Le coffre reste ouvert pendant ta séance</h3><p>La copie de travail est prête${t.outil === "rstudio" ? " et RStudio s’ouvre dessus" : ` : ${explorateur()} s’ouvre dessus`}. Tant que le coffre est ouvert, les programmes lancés avec ton compte peuvent lire les vraies données : garde les outils d’IA fermés.</p><div class="rangee"><button class="bouton ambre" type="button" data-action="refermer">J’ai fini : refermer le coffre à clé</button></div></div>`;
    }
    if (t.genre === "nouveau-sans-donnees" && coffreOuvert) {
      return `<div class="suite coffre-ouvert"><h3>Dépose tes vraies données dans le coffre</h3><p>${surWindows() ? "L’Explorateur" : "Le Finder"} s’est ouvert sur le dossier des vraies données du projet, dans le coffre. Glisse-y tes fichiers, puis fabrique le sosie : le coffre se refermera à clé.</p><div class="rangee"><button class="bouton principal" type="button" data-action="creer">Fabriquer le sosie</button><button class="bouton" type="button" data-action="refermer">Refermer le coffre</button></div></div>`;
    }
    if (t.genre === "executer" || t.genre === "verifier") {
      return `<div class="suite"><h3>Résultats vérifiés</h3><p>Seuls les fichiers marqués ✅ ont été copiés dans <code>resultats_verifies/</code>, où l’IA peut les lire. Les autres restent dans le coffre.</p><div class="rangee"><button class="bouton principal" type="button" data-action="resultats">Ouvrir les résultats vérifiés</button><button class="bouton" type="button" data-action="vscode">Ouvrir dans VS Code</button>${fermer}</div></div>`;
    }
    if (t.genre === "creer" || t.genre === "ajouter" || t.genre === "nouveau") {
      return `<div class="suite"><h3>Le sosie est prêt</h3><p>Ouvre le projet dans VS Code et demande par exemple à ton assistant d’IA : « Lis donnees/FICHE_SOSIE.md et propose-moi un plan d’analyse. »</p><div class="rangee"><button class="bouton principal" type="button" data-action="vscode">Ouvrir dans VS Code</button>${fermer}</div></div>`;
    }
    if (t.genre === "exemple") {
      return `<div class="suite"><h3>Le projet d’exemple est prêt</h3><p>Ses données sont entièrement fictives : essaie tout, sans risque.</p><div class="rangee"><button class="bouton principal" type="button" data-action="vscode">Ouvrir dans VS Code</button>${fermer}</div></div>`;
    }
    return `<div class="suite"><div class="rangee">${fermer}</div></div>`;
  }

  function vueReglages() {
    const d = etat.donnees || {};
    const c = d.coffre || {};
    return `<section class="page">
      <h1 class="titre-page">Réglages</h1>
      <p class="sous-titre">Sosie ${html(d.version || "")}, sur cet ordinateur.</p>
      <ul class="reglages">
        <li><div><strong>Réparer ou mettre à jour Sosie</strong><span>Télécharge la dernière version et vérifie l’installation sur des données fictives, dans une fenêtre ${surWindows() ? "à part" : "du Terminal"}. Sosie se rouvre à la fin.</span></div><button class="bouton" type="button" data-action="reparer">Mettre à jour</button></li>
        ${surWindows() ? "" : `<li><div><strong>Exclure le coffre de Spotlight</strong><span>À faire une fois : la recherche de macOS ne répertorie plus les noms de tes fichiers de vraies données.</span></div><button class="bouton" type="button" data-action="spotlight">Exclure…</button></li>`}
        <li><div><strong>Emplacement des nouveaux projets</strong><span><code>${html(d.dossier_projets || "")}</code></span></div><button class="bouton" type="button" data-action="changer-dossier-defaut">Changer…</button></li>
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
    if (s) s.innerHTML = suite(t);
  }

  async function lancerTache({ titre, sousTitre, liste, genre, outil }) {
    if (etat.tache && !etat.tache.fini) {
      afficher("action");
      return;
    }
    const t = { titre, sousTitre, liste, genre, outil, texte: "", position: 0, fini: false, code: null };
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
        if (etat.tache === t && etat.vue === "action") ajouterJournal(r.texte);
      }
      if (r) t.position = r.position;
      if (r && r.fini) {
        t.fini = true;
        t.code = Number(r.code);
      } else {
        await pause(300);
      }
    }
    await rafraichir(false);
    if (etat.vue === "action" && etat.tache === t) majFinAction();
  }

  async function choisirFichiers(invite, depart, multiple = true) {
    const r = await pont.appeler("choisir-fichiers", { invite, multiple, depart: depart || "" });
    return Array.isArray(r) ? r.filter(Boolean) : [];
  }

  async function choisirDossier(invite, depart) {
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

  const actions = {
    async projet(b) {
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
    reglages() {
      afficher("reglages");
    },
    async "mode-emploi"() {
      await commande("mode-emploi");
    },
    async exemple() {
      const d = etat.donnees || {};
      await lancerTache({ titre: "Projet d’exemple", sousTitre: "Des données entièrement fictives, pour tout essayer sans risque.", liste: ["exemple", d.dossier_projets || ""], genre: "exemple" });
      const p = ((etat.donnees && etat.donnees.projets) || []).find((x) => x.nom === "EXEMPLE_SOSIE");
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
    async resultats() {
      const p = projetActif();
      if (p) await commande("montrer-resultats", p.racine);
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
      await lancerTache({ titre: "État et protection", sousTitre: p.nom, liste: ["etat", p.racine], genre: "etat" });
    },
    async executer() {
      const p = projetActif();
      if (!p) return;
      const sep = surWindows() ? "\\" : "/";
      const choix = await choisirFichiers("Choisis le script à lancer sur les VRAIES données (R, Python, Quarto…) :", p.racine + sep + "scripts", false);
      if (!choix.length) return;
      await lancerTache({ titre: `Lancement de ${nomFichier(choix[0])}`, sousTitre: `Sur les vraies données de ${p.nom}, dans le coffre`, liste: ["executer", p.racine, choix[0]], genre: "executer" });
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
      afficher(etat.vue);
    },
    async "choisir-dossier-donnees"() {
      const f = etat.formulaire;
      const choix = await choisirDossier("Choisis le dossier de tes vraies données :");
      if (!choix) return;
      Object.assign(f, { elements: [choix], genre: "dossier" });
      afficher(etat.vue);
    },
    "plus-tard"() {
      Object.assign(etat.formulaire, { elements: [], genre: "plus-tard" });
      afficher("nouveau");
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
      const f = etat.formulaire;
      const nom = nettoyerNom(f.nom);
      if (!nom) return;
      await commande("memoriser-dossier", f.dossier);
      const sep = surWindows() ? "\\" : "/";
      etat.projet = f.dossier + sep + nom;
      etat.formulaire = null;
      const sansDonnees = f.genre === "plus-tard" || !f.elements.length;
      await lancerTache({ titre: `Nouveau projet ${nom}`, sousTitre: sansDonnees ? "Création du dossier et de sa part du coffre" : "Rangement des vraies données au coffre, puis fabrication du sosie", liste: ["nouveau", nom, f.dossier, f.mode, ...f.elements], genre: sansDonnees ? "nouveau-sans-donnees" : "nouveau" });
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
        corps: `<h3>Le coffre est ouvert</h3><p>${surWindows() ? "L’Explorateur" : "Le Finder"} s’est ouvert sur le dossier des vraies données de ${html(p.nom)}. Glisse-y tes fichiers, puis refais le sosie : le coffre se refermera à clé.</p>`,
        boutons: `<button class="bouton principal" type="button" data-action="creer">Refaire le sosie</button><button class="bouton" type="button" data-action="refermer">Refermer le coffre</button>`,
      };
      afficher("info");
    },
    "ouvrir-coffre"() {
      const p = projetActif();
      if (!p) return;
      etat.info = {
        titre: "Ouvrir le coffre du projet",
        corps: `<h3>Les vraies données de ${html(p.nom)} vont s’afficher dans ${explorateur()}</h3><p>Tant que le coffre est ouvert, les programmes lancés avec ton compte, IA comprises, peuvent les lire. Ferme d’abord les outils d’IA, et ne montre jamais ces fichiers à une IA.</p>`,
        boutons: `<button class="bouton prudence" type="button" data-action="confirmer-ouvrir-coffre">Ouvrir le coffre</button><button class="bouton discret" type="button" data-action="retour-projet">Annuler</button>`,
      };
      afficher("info");
    },
    async "confirmer-ouvrir-coffre"() {
      const p = projetActif();
      if (!p) return;
      await commande("ouvrir-coffre", p.racine);
      await rafraichir(false);
      infoCoffreOuvert("Le coffre est ouvert", `<h3>Quand tu as fini, referme-le</h3><p>${surWindows() ? "L’Explorateur" : "Le Finder"} montre les vraies données de ${html(p.nom)}. Tant que le coffre est ouvert, les programmes lancés avec ton compte peuvent les lire.</p>`);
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
    const action = actions[b.dataset.action];
    if (!action) return;
    e.preventDefault();
    try {
      await action(b);
    } catch (err) {
      etat.info = { titre: "Un problème est survenu", corps: `<p>${html(err.message)}</p>`, boutons: `<button class="bouton" type="button" data-action="retour-projet">Revenir</button>` };
      afficher("info");
    }
  });

  document.addEventListener("input", (e) => {
    if (e.target.id !== "nom-projet" || !etat.formulaire) return;
    etat.formulaire.nom = e.target.value;
    const propre = nettoyerNom(e.target.value);
    const apercu = $("#apercu-nom");
    if (apercu) apercu.innerHTML = propre && propre !== e.target.value.trim() ? `Le dossier s’appellera <code>${html(propre)}</code>` : "";
    const valeur = contenu.querySelector(".ligne-choix .valeur");
    if (valeur) valeur.textContent = abreger(etat.formulaire.dossier) + (propre ? (surWindows() ? "\\" : "/") + propre : "");
    const bouton = contenu.querySelector("[data-action='creer-projet']");
    if (bouton) bouton.disabled = !(propre && etat.formulaire.dossier && (etat.formulaire.elements.length || etat.formulaire.genre === "plus-tard"));
  });

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && (etat.vue === "nouveau" || etat.vue === "ajouter" || etat.vue === "info")) actions["retour-projet"]();
    if (e.key === "Enter" && e.target.id === "nom-projet") {
      const b = contenu.querySelector("[data-action='creer-projet']");
      if (b && !b.disabled) b.click();
    }
  });

  window.sosieEssai = async () => {
    const resultats = [];
    const brut = await pont.appeler("etat");
    const d = JSON.parse(brut);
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
    return resultats.join(" ");
  };

  document.addEventListener("contextmenu", (e) => {
    const champ = e.target.closest && e.target.closest("input, textarea");
    const choisi = String(window.getSelection ? window.getSelection() : "").trim();
    if (!champ && !choisi) e.preventDefault();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "F5" || ((e.metaKey || e.ctrlKey) && String(e.key).toLowerCase() === "r")) e.preventDefault();
  });

  async function demarrer() {
    if (Demo.actif) document.body.classList.add("mode-demo");
    afficher("chargement");
    await rafraichir(true);
    if (etat.erreur && !etat.donnees) {
      afficher("absent");
      return;
    }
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
