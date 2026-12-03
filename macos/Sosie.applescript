use AppleScript version "2.7"
use framework "Foundation"
use framework "AppKit"
use framework "WebKit"
use scripting additions

property fenetre : missing value
property vue : missing value
property aide : ""
property taches : {}
property quitterApres : false
property fermeture : false

on run
	set fermeture to false
	set quitterApres to false
	set taches to {}
	set aide to POSIX path of (path to resource "sosie-app.sh")
	my creerFenetre()
end run

on reopen
	if fenetre is not missing value then fenetre's makeKeyAndOrderFront:(missing value)
	current application's NSApp's activateIgnoringOtherApps:true
end reopen

on creerFenetre()
	set dossier to (POSIX path of (path to me)) & "Contents/Resources/interface/"
	set largeur to 1120
	set hauteur to 740
	set fenetre to current application's NSWindow's alloc()'s initWithContentRect:{{0, 0}, {largeur, hauteur}} styleMask:32783 backing:2 defer:false
	fenetre's setTitle:"Sosie"
	fenetre's setTitlebarAppearsTransparent:true
	fenetre's setTitleVisibility:1
	fenetre's setMinSize:{900, 600}
	fenetre's setReleasedWhenClosed:false
	fenetre's setBackgroundColor:(current application's NSColor's colorWithSRGBRed:0.18 green:0.094 blue:0.345 alpha:1.0)
	fenetre's setDelegate:me
	set configuration to current application's WKWebViewConfiguration's alloc()'s init()
	(configuration's userContentController())'s addScriptMessageHandler:me |name|:"sosie"
	set vue to current application's WKWebView's alloc()'s initWithFrame:{{0, 0}, {largeur, hauteur}} configuration:configuration
	vue's setAutoresizingMask:18
	vue's setValue:false forKey:"drawsBackground"
	(fenetre's contentView())'s addSubview:vue
	set page to current application's NSURL's fileURLWithPath:(dossier & "index.html")
	set racine to current application's NSURL's fileURLWithPath:dossier isDirectory:true
	vue's loadFileURL:page allowingReadAccessToURL:racine
	if not ((fenetre's setFrameUsingName:"Sosie") as boolean) then fenetre's |center|()
	fenetre's setFrameAutosaveName:"Sosie"
	fenetre's makeKeyAndOrderFront:(missing value)
	current application's NSApp's activateIgnoringOtherApps:true
end creerFenetre

on userContentController:controleur didReceiveScriptMessage:message
	set corps to message's body()
	set numero to corps's objectForKey:"numero"
	set quoi to (corps's objectForKey:"quoi") as text
	set quitterApres to false
	try
		set valeur to my traiter(quoi, corps)
		my repondre(numero, true, valeur, "")
	on error msg
		my repondre(numero, false, missing value, msg)
	end try
	if quitterApres then tell me to quit
end userContentController:didReceiveScriptMessage:

on traiter(quoi, corps)
	if quoi is "etat" then return my shell({"etat-interface"})
	if quoi is "commande" then return my shell(my liste(corps, "liste"))
	if quoi is "tache" then return my demarrerTache(my liste(corps, "liste"))
	if quoi is "suivre" then return my suivreTache((corps's objectForKey:"tache") as text, (corps's objectForKey:"position") as integer)
	if quoi is "choisir-fichiers" then return my choisirFichiers(my texte(corps, "invite"), my texte(corps, "depart"), my vrai(corps, "multiple"))
	if quoi is "choisir-dossier" then return my choisirDossier(my texte(corps, "invite"), my texte(corps, "depart"))
	if quoi is "terminal" then
		my lancerTerminal(my liste(corps, "liste"), my vrai(corps, "rouvrir"))
		set quitterApres to true
		return ""
	end if
	if quoi is "pret" then
		if (do shell script "test -f \"${XDG_CONFIG_HOME:-$HOME/.config}/sosie/essai-interface\" && echo oui || echo non") is "oui" then return "essai"
		return ""
	end if
	if quoi is "resultat-essai" then
		do shell script "printf '%s\\n' " & quoted form of my texte(corps, "texte") & " > \"${XDG_CONFIG_HOME:-$HOME/.config}/sosie/essai-interface-resultat.txt\""
		return ""
	end if
	error "Demande inconnue : " & quoi
end traiter

on texte(corps, cle)
	set valeur to corps's objectForKey:cle
	if valeur is missing value then return ""
	return valeur as text
end texte

on vrai(corps, cle)
	set valeur to corps's objectForKey:cle
	if valeur is missing value then return false
	return valeur as boolean
end vrai

on liste(corps, cle)
	set valeur to corps's objectForKey:cle
	if valeur is missing value then return {}
	return valeur as list
end liste

on repondre(numero, reussi, valeur, erreur)
	set reponse to current application's NSMutableDictionary's dictionary()
	reponse's setObject:numero forKey:"numero"
	reponse's setObject:reussi forKey:"ok"
	if valeur is missing value then
		reponse's setObject:(current application's NSNull's |null|()) forKey:"valeur"
	else
		reponse's setObject:valeur forKey:"valeur"
	end if
	reponse's setObject:erreur forKey:"erreur"
	set donnees to current application's NSJSONSerialization's dataWithJSONObject:reponse options:0 |error|:(missing value)
	set json to (current application's NSString's alloc()'s initWithData:donnees encoding:4) as text
	vue's evaluateJavaScript:("sosieRecevoir(" & json & ")") completionHandler:(missing value)
end repondre

on shell(arguments)
	set ligne to quoted form of aide
	repeat with a in arguments
		set ligne to ligne & " " & quoted form of (a as text)
	end repeat
	return do shell script ligne without altering line endings
end shell

on demarrerTache(arguments)
	set dossier to do shell script "mktemp -d \"${TMPDIR:-/tmp}/sosie-tache.XXXXXX\""
	set journal to dossier & "/journal.txt"
	(current application's NSFileManager's defaultManager())'s createFileAtPath:journal |contents|:(missing value) attributes:(missing value)
	set sortie to current application's NSFileHandle's fileHandleForWritingAtPath:journal
	set tache to current application's NSTask's alloc()'s init()
	tache's setLaunchPath:"/bin/bash"
	tache's setArguments:({aide} & arguments)
	set environnement to (current application's NSProcessInfo's processInfo()'s environment())'s mutableCopy()
	environnement's setObject:"1" forKey:"SOSIE_INTERFACE"
	tache's setEnvironment:environnement
	tache's setCurrentDirectoryPath:(POSIX path of (path to home folder))
	tache's setStandardOutput:sortie
	tache's setStandardError:sortie
	tache's setStandardInput:(current application's NSFileHandle's fileHandleWithNullDevice())
	tache's |launch|()
	sortie's closeFile()
	set end of taches to {cle:dossier, tache:tache, journal:journal}
	return dossier
end demarrerTache

on suivreTache(cle, depuis)
	set trouve to missing value
	repeat with t in taches
		if (cle of t) is cle then set trouve to contents of t
	end repeat
	if trouve is missing value then error "Action introuvable."
	set tache to tache of trouve
	set fini to not ((tache's isRunning()) as boolean)
	set lecteur to current application's NSFileHandle's fileHandleForReadingAtPath:(journal of trouve)
	lecteur's seekToFileOffset:depuis
	set donnees to lecteur's readDataToEndOfFile()
	lecteur's closeFile()
	set taille to (donnees's |length|()) as integer
	set utile to taille
	if (not fini) and taille > 0 then
		set saut to (current application's NSString's stringWithString:linefeed)'s dataUsingEncoding:4
		set dernier to donnees's rangeOfData:saut options:1 range:{location:0, |length|:taille}
		if (location of dernier) > taille then
			set utile to 0
		else
			set utile to (location of dernier) + 1
		end if
	end if
	set lu to ""
	if utile > 0 then
		set morceau to donnees's subdataWithRange:{location:0, |length|:utile}
		set chaine to current application's NSString's alloc()'s initWithData:morceau encoding:4
		if chaine is missing value then set chaine to current application's NSString's alloc()'s initWithData:morceau encoding:5
		set lu to chaine as text
	end if
	set code to missing value
	if fini then set code to (tache's terminationStatus()) as integer
	return {texte:lu, |position|:(depuis + utile), fini:fini, code:code}
end suivreTache

on tacheEnCours()
	repeat with t in taches
		if ((tache of t)'s isRunning()) as boolean then return true
	end repeat
	return false
end tacheEnCours

on emplacement(chemin)
	if chemin is "" then return missing value
	try
		return (chemin as POSIX file) as alias
	on error
		return missing value
	end try
end emplacement

on choisirFichiers(invite, depart, plusieurs)
	activate
	set depuis to my emplacement(depart)
	try
		if depuis is missing value then
			set lesFichiers to choose file with prompt invite multiple selections allowed plusieurs
		else
			set lesFichiers to choose file with prompt invite default location depuis multiple selections allowed plusieurs
		end if
	on error number -128
		return {}
	end try
	if class of lesFichiers is not list then set lesFichiers to {lesFichiers}
	set chemins to {}
	repeat with f in lesFichiers
		set end of chemins to POSIX path of f
	end repeat
	return chemins
end choisirFichiers

on choisirDossier(invite, depart)
	activate
	set depuis to my emplacement(depart)
	try
		if depuis is missing value then
			set d to choose folder with prompt invite
		else
			set d to choose folder with prompt invite default location depuis
		end if
	on error number -128
		return ""
	end try
	return POSIX path of d
end choisirDossier

on lancerTerminal(arguments, rouvrir)
	set ligne to "exec "
	if rouvrir then set ligne to ligne & "env SOSIE_ROUVRIR=1 "
	set ligne to ligne & quoted form of aide
	repeat with a in arguments
		set ligne to ligne & " " & quoted form of (a as text)
	end repeat
	set contenu to "#!/bin/bash" & linefeed & "printf '\\033]0;Sosie\\007'" & linefeed & "clear" & linefeed & ligne & linefeed
	set dossierTmp to do shell script "mktemp -d \"${TMPDIR:-/tmp}/sosie.XXXXXX\""
	set fichier to dossierTmp & "/Sosie.command"
	do shell script "printf '%s' " & quoted form of contenu & " > " & quoted form of fichier & " && chmod 700 " & quoted form of fichier & " && open -a Terminal " & quoted form of fichier
end lancerTerminal

on windowShouldClose:expediteur
	tell me to quit
	return false
end windowShouldClose:

on quit
	if fermeture then
		continue quit
		return
	end if
	if my tacheEnCours() then
		activate
		set r to display dialog "Une action de Sosie est en cours. Si tu quittes maintenant, elle continue sans que tu puisses la suivre." buttons {"Attendre", "Quitter quand même"} default button "Attendre" with title "Sosie" with icon caution
		if button returned of r is "Attendre" then return
	end if
	set fermeture to true
	try
		if (do shell script quoted form of aide & " etat-coffre") is "ouvert" then do shell script quoted form of aide & " fermer-coffre"
	end try
	set fenetre to missing value
	set vue to missing value
	set taches to {}
	continue quit
end quit
