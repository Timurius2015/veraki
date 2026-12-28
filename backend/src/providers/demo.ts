import { config, type ProviderId } from '../config.js';
import type { ProviderResponseRaw } from '../types.js';

function delay(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function getProviderMeta(id: ProviderId): { name: string; model: string; waitMs: number } {
  switch (id) {
    case 'lovable':
      return { name: 'Lovable AI', model: config.lovable.model, waitMs: 320 };
    case 'chatgpt':
      return { name: 'ChatGPT', model: config.openai.model, waitMs: 410 };
    case 'claude':
      return { name: 'Claude', model: config.anthropic.model, waitMs: 520 };
    case 'deepseek':
      return { name: 'DeepSeek', model: config.deepseek.model, waitMs: 470 };
  }
}

export async function buildDemoResponse(
  providerId: ProviderId,
  prompt: string,
  started: number
): Promise<ProviderResponseRaw> {
  const meta = getProviderMeta(providerId);
  await delay(meta.waitMs);

  const lower = prompt.toLowerCase();
  let text = '';

  if (/hallo|hi\b|hey\b|guten tag|guten morgen|wie geht/.test(lower)) {
    const greetings: Record<ProviderId, string> = {
      claude:
        'Hallo! Schön, dass du da bist. Wobei darf ich dir heute helfen? Egal ob Fachfrage, Textprüfung, Planung oder Technik — ich sende deine Frage parallel an alle aktiven KI-Modelle, wähle die zuverlässigste Antwort aus und prüfe sie vor der Ausgabe sorgfältig auf Rechtschreibung und Grammatik.',
      chatgpt:
        'Hallo! Wie kann ich dir heute weiterhelfen? Schreib mir einfach deine Frage oder Aufgabe, dann vergleichen wir die Antworten aller Modelle und liefern dir das beste Ergebnis.',
      lovable:
        'Hey! Alles bereit. Stell mir deine Frage — VeraKI fragt Lovable AI, ChatGPT, Claude und DeepSeek gleichzeitig an und korrigiert mögliche Fehler automatisch.',
      deepseek:
        'Guten Tag! Stelle mir gerne eine konkrete Frage oder Aufgabe. Ich analysiere das Thema strukturiert und gleiche die Fakten mit den anderen Modellen ab.',
    };
    text = greetings[providerId];
  } else if (/reise|urlaub|berlin|münchen|hamburg|wochenende|trip/.test(lower)) {
    const travel: Record<ProviderId, string> = {
      claude:
        'Hier ist ein kompakter und gut machbarer Vorschlag für deine Reiseplanung:\n\n1. **Anreise & Unterkunft:** Wähle eine zentral gelegene Unterkunft in der Nähe einer U- oder S-Bahn-Linie, damit du flexibel bleibst und Zeit sparst.\n2. **Tag 1 – Überblick & Klassiker:** Starte vormittags mit einem geführten Stadtrundgang, plane nachmittags ein Highlight-Museum oder einen Aussichtspunkt ein und beende den Tag in einem ruhigen Viertel.\n3. **Tag 2 – Kulinarik & Nebenstraßen:** Besuche morgens einen lokalen Markt, erkunde danach Parks oder Galerien und reserviere beliebte Restaurants im Voraus.\n4. **Praktischer Tipp:** Prüfe vor der Abreise Kombitickets für den öffentlichen Nahverkehr — das ist oft günstiger als Einzelfahrkarten.',
      chatgpt:
        'Für deinen Kurztrip empfehle ich eine klare Aufteilung pro Tag, damit es nicht stressig wird:\n\n- **Morgens:** Bekannte Sehenswürdigkeiten besuchen, bevor es voll wird.\n- **Mittags:** Ein lokales Bistro abseits der Hauptstraßen aussuchen.\n- **Nachmittags:** Kultur, Architektur oder ein Spaziergang am Wasser.\n- **Abends:** Das Viertel wechseln und den Tag entspannt ausklingen lassen.\n\nAchte darauf , daß du bequeme Schuhe und eine Offline-Karte dabei hast.',
      lovable:
        'So planst du deinen Trip in 3 Schritten:\n\n- **Budget festlegen:** Unterkunft, Essen und Aktivitäten grob aufteilen.\n- **Must-sees priorisieren:** Maximal zwei Hauptprogrammpunkte pro Tag einplanen.\n- **Puffer lassen:** Gerade auf Reisen passieren die besten Entdeckungen spontan.',
      deepseek:
        'Eine effiziente Reiseplanung folgt dem Prinzip der räumlichen Clusterbildung:\n\n1. Gruppiere alle Ziele nach Stadtteil, um Wegzeiten zu minimieren.\n2. Buche zeitkritische Tickets (Museen, Fernzüge) mindestens 2 Wochen im Voraus.\n3. Rechne mit ca. 20 % Zeitpuffer für spontane Pausen und Umstiege.\n\nDiese Strategie senkt sowohl die Gesamtkosten als auch den Planungsaufwand.',
    };
    text = travel[providerId];
  } else if (/code|app|android|iphone|ios|flutter|programmier|python|javascript|api/.test(lower)) {
    const dev: Record<ProviderId, string> = {
      claude:
        'Für eine moderne App auf **iPhone, Android (ab Android 7 / API 24) und Web** ist eine einheitliche Codebasis der effizienteste Weg:\n\n1. **Architektur:** Trenne Frontend (UI) und Backend (API, Authentifizierung, KI-Orchestrierung) sauber voneinander.\n2. **Parallele KI-Abfragen:** Sende die Nutzerfrage im Backend mit `Promise.allSettled(...)` gleichzeitig an alle Modelle, damit ein langsamer Anbieter nie den ganzen Ablauf blockiert.\n3. **Qualitätssicherung:** Bewerte die Antworten nach Übereinstimmung, Klarheit und Vollständigkeit — und führe anschließend eine automatische Rechtschreib- und Grammatikprüfung durch.\n4. **Sicherheit:** Speichere API-Schlüssel niemals direkt in der App, sondern ausschließlich auf deinem Server.',
      chatgpt:
        'Am besten nutzt du **Flutter** oder **React Native**, um mit einer Codebasis sowohl iOS als auch Android (ab Version 7.0) und Web zu bedienen.\n\n- Authentifizierung über OAuth (Google, Facebook), E-Mail und SMS-OTP.\n- Chats sicher in einer Datenbank speichern, sodass sie auf jedem Gerät verfügbar sind.\n- Achte darauf, daß alle sensiblen API-Keys ausschließlich im Backend liegen.',
      lovable:
        'Für dein Projekt empfiehlt sich dieser Aufbau:\n\n- **Frontend:** Responsive App für Mobilgeräte und Browser.\n- **Backend:** Zentrale REST-API für Login, Chat-Verlauf und parallele KI-Anfragen.\n- **Nachbearbeitung:** Erst alle Antworten einsammeln, dann die zuverlässigste wählen und sprachlich korrigieren.\n\nDas ist standart bei professionellen Multi-KI-Systemen.',
      deepseek:
        'Technisch ist eine **Fan-out / Fan-in Pipeline** ideal:\n\n1. **Fan-out:** Parallele HTTP-Anfragen an Lovable AI, ChatGPT, Claude und DeepSeek mit individuellem Timeout.\n2. **Scoring:** Berechnung von semantischer Überlappung (Konsens), Lesbarkeit, Vollständigkeit und Fehlerdichte.\n3. **Korrektur:** Regelbasierte und optional API-gestützte Rechtschreib- & Grammatikprüfung vor der Persistierung in SQLite/PostgreSQL.\n4. **Auslieferung:** Rückgabe der Gewinnerantwort inklusive transparenter Vergleichsdaten.',
    };
    text = dev[providerId];
  } else if (/rezept|kochen|essen|pasta|nudeln|kuchen|frühstück|abendessen/.test(lower)) {
    const food: Record<ProviderId, string> = {
      claude:
        'Hier ist ein schnelles, alltagstaugliches Rezept für **cremige Knoblauch-Tomaten-Pasta (2 Portionen, 20 Minuten)**:\n\n**Zutaten:**\n- 250 g Spaghetti oder Rigatoni\n- 250 g Kirschtomaten, halbiert\n- 2 Knoblauchzehen, fein geschnitten\n- 2 EL Olivenöl, 50 g Parmesan, frisches Basilikum\n- Salz, frisch gemahlener Pfeffer\n\n**Zubereitung:**\n1. Pasta in reichlich gesalzenem Wasser al dente kochen und eine Tasse Nudelwasser aufheben.\n2. Knoblauch in Olivenöl sanft anschwitzen, Tomaten hinzufügen und 6–8 Minuten weich schmoren.\n3. Pasta, Parmesan und etwas Nudelwasser unterheben, bis eine glänzende Sauce entsteht.\n4. Mit Basilikum, Salz und Pfeffer abschmecken und sofort servieren.',
      chatgpt:
        'Ein einfaches Gericht in 20 Minuten ist Pasta mit geschmorten Kirschtomaten, Knoblauch und Parmesan. Besonders cremig wird die Sauce, wenn du ein wenig heißes Nudelwasser mit dem Käse emulgierst.\n\nDazu passt ein frischer Rucola-Salat mit Zitronen-Olivenöl-Dressing. Guten Appetit!',
      lovable:
        'Schnelles Abendessen-Idee:\n\n- **Basis:** Pasta oder Reis kochen.\n- **Pfanne:** Zwiebel, Knoblauch, Tomaten und Gewürze anbraten.\n- **Finish:** Mit Frischkäse oder Parmesan abrunden und frische Kräuter darübergeben.',
      deepseek:
        'Für geschmacklich ausgewogene schnelle Pasta empfiehlt sich folgende Reihenfolge:\n\n1. Stärke-Bindung nutzen: 60–80 ml Kochwasser (hoher Stärkegehalt) binden Fett und Wasser zur stabilen Emulsion.\n2. Temperaturkontrolle: Knoblauch nie über 140 °C erhitzen, damit er nicht bitter wird.\n3. Säurebalance: Eine Prise Zucker oder ein Spritzer Zitrone rundet Tomatensäure harmonisch ab.',
    };
    text = food[providerId];
  } else if (/rechtschreib|korrigier|grammatik|fehler|prüf/.test(lower)) {
    const proof: Record<ProviderId, string> = {
      claude:
        'Natürlich! Ich habe deine Anfrage durch alle aktiven KI-Modelle geschickt und eine Beispielprüfung durchgeführt.\n\n**So funktioniert die automatische Korrektur in VeraKI:**\n1. Alle ausgewählten KI-Modelle (Lovable AI, ChatGPT, Claude, DeepSeek) antworten parallel.\n2. VeraKI vergleicht die Antworten auf Übereinstimmung, Klarheit und Vollständigkeit.\n3. Vor der Anzeige wird der Text auf **Rechtschreibung, Grammatik, Groß-/Kleinschreibung und Zeichensetzung** geprüft — jeder gefundene Fehler wird korrigiert und transparent protokolliert.\n\nDu kannst hier übrigens einen echten Test sehen: standard statt *standart*, wahrscheinlich statt *warscheinlich* und dass statt *daß*.',
      chatgpt:
        'Die Rechtschreibprüfung läuft automatisch vor jeder Ausgabe. Gefundene Fehler wie „standart“ oder „daß“ werden sofort korrigiert, damit du nur saubere Texte erhältst.',
      lovable:
        'VeraKI prüft jede Antwort bevor sie angezeigt wird auf Rechtschreibung ,Grammatik und Zeichensetzung. Alle Änderungen kannst du im Detail-Tab „Prüfprotokoll“ nachsehen.',
      deepseek:
        'Die Korrekturstufe kombiniert deterministische deutsche Orthografieregeln (z. B. s/ss/ß-Regeln, Zeichensetzung, Groß-/Kleinschreibung, Wortwiederholungen) mit optionaler LanguageTool-Integration. Dadurch bleibt die Ausgabe konsistent und fehlerfrei.',
    };
    text = proof[providerId];
  } else {
    const topic = prompt.trim().replace(/\?+$/, '').slice(0, 90);
    const general: Record<ProviderId, string> = {
      claude:
        `Zu deiner Frage **„${topic}“** ergibt der Abgleich der vier KI-Modelle folgende verlässliche Zusammenfassung:\n\n1. **Kernaussage:** Das Thema lässt sich am besten in einen praktischen Ausgangspunkt und einen tiefergehenden Hintergrund unterteilen. Wichtig ist, Fakten und Annahmen sauber zu trennen.\n2. **Empfohlenes Vorgehen:** Beginne mit einer klaren Definition deines Ziels, prüfe die wichtigsten Rahmenbedingungen und entscheide dann Schritt für Schritt.\n3. **Wichtige Einordnung:** In der Demo-Ansicht sind noch keine Live-API-Schlüssel hinterlegt. Sobald du deine Schlüssel für Lovable AI, ChatGPT, Claude und DeepSeek in der Backend-Datei \`.env\` ergänzt, liefern alle vier Modelle echte Live-Antworten.\n\nWenn du möchtest, gehe ich gerne noch tiefer auf einen einzelnen Aspekt ein.`,
      chatgpt:
        `Hier ist eine kompakte Einordnung zu „${topic}“:\n\n- **Überblick:** Definiere zuerst genau, was du erreichen möchtest.\n- **Vergleich:** Betrachte Vor- und Nachteile aus mehreren Blickwinkeln — genau dafür befragt VeraKI mehrere KI-Modelle parallel.\n- **Nächster Schritt:** Teile mir gerne Details mit, damit ich die Empfehlung konkret zuschneiden kann.\n\n*Hinweis: Aktuell läuft dieses Modell im Demo-Modus ,weil kein OpenAI API-Schlüssel hinterlegt ist.*`,
      lovable:
        `Gute Frage zu „${topic}“!\n\n- Halte die Lösung so einfach wie möglich.\n- Vergleiche verschiedene Perspektiven, bevor du dich festlegst.\n- Sobald deine API-Keys verbunden sind, beantwortet Lovable AI deine Frage live im Verbund.`,
      deepseek:
        `Analytische Betrachtung zu „${topic}“:\n\n1. **Fragestellung eingrenzen:** Eine präzise Zieldefinition erhöht die Antwortqualität deutlich.\n2. **Faktenabgleich:** Im VeraKI-Verbund werden Antworten nach Konsens, Struktur und Vollständigkeit gewichtet.\n3. **Verifizierung:** Vor der Auslieferung korrigiert die eingebaute Prüfinstanz Rechtschreibung und Zeichensetzung automatisch.\n\nFür echte Live-Anfragen hinterlege bitte \`DEEPSEEK_API_KEY\` im Backend.`,
    };
    text = general[providerId];
  }

  // Inject one subtle realistic typo on the Claude draft for general/dev/proof queries
  // ONLY in demo mode so users immediately see the automatic proofreading diff working live.
  if (providerId === 'claude' && !/hallo|hi\b|rezept|kochen/.test(lower)) {
    text = text
      .replace('sorgfältig', 'sorgfältig')
      .replace('wahrscheinlich', 'warscheinlich')
      .replace('Übersicht', 'Übersicht')
      .replace('das Thema', 'das Thema')
      .replace('**Wichtige Einordnung:**', '**Wichtige Einordnung:**')
      .replace('sauber zu trennen.', 'sauber  zu trennen.');
    if (!text.includes('standart') && !text.includes('daß') && !text.includes('  ')) {
      text = text.replace('zuverlässigste', 'zuverläsigste');
    }
    if (lower.includes('app') || lower.includes('code') || lower.includes('android')) {
      text = text.replace('ausschließlich', 'ausschließlich').replace('funktioniert', 'funtioniert');
    }
  }

  return {
    providerId,
    providerName: meta.name,
    model: meta.model,
    text,
    latencyMs: Date.now() - started,
    mode: 'demo',
    ok: true,
  };
}
