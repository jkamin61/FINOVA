#import "!setup.typ": setup
#show: setup

// Rozdział można kompilować samodzielnie lub przez Main.typ.
// Diagramy powstają w Lucid i są wklejane jako PNG z Assets/Entities/.
// Po eksporcie diagramu domeny zamień erd-todo(...) na erd(...).

#let erd(path, caption) = figure(
  image(path, width: 100%),
  caption: caption,
)

#let erd-todo(path, caption) = figure(
  rect(width: 100%, height: 5cm, stroke: (paint: luma(160), dash: "dashed"))[
    #align(center + horizon)[
      #text(fill: luma(120))[Miejsce na diagram z Lucid: #raw(path)]
    ]
  ],
  kind: image,
  caption: caption,
)

#let entity(title, table-name, purpose: [], attributes: [], relations: [], rules: []) = block(breakable: false)[
  #heading(level: 3, title)
  #text(size: 10pt)[*Tabela:* #raw(table-name)]
  #v(3pt)
  #{
    set text(size: 10pt)
    set par(justify: false)
    show raw: set text(size: 9pt)
    table(
      columns: (2.5cm, 1fr),
      align: left + top,
      inset: 6pt,
      stroke: 0.5pt + luma(190),
      fill: (x, y) => if x == 0 { luma(245) } else { none },
      [*Opis*], purpose,
      [*Atrybuty*], attributes,
      [*Relacje*], relations,
      [*Reguły*], rules,
    )
  }
]

#pagebreak(weak: true)
= Encje systemu FINOVA

Rozdział przedstawia proponowany model logiczny danych systemu *FINOVA*,
obejmujący 22 encje domenowe. Model wspiera zarządzanie organizacjami,
rachunkami i walutami, import danych, ewidencję faktur, uzgadnianie płatności
oraz raportowanie i audyt. Nazwy tabel i atrybutów zapisano po angielsku,
a ich znaczenie opisano po polsku.

*Status:* projekt roboczy modelu logicznego, opracowany na podstawie
przypadków użycia UC-01--UC-07. Jest to opis planowanej struktury, a nie
dokumentacja zaimplementowanej bazy. Docelową bazą danych jest
Microsoft SQL Server (T-SQL), dlatego typy danych podano w notacji
SQL Server. Szczegóły wymagające uzgodnienia zebrano na końcu rozdziału.

== Założenia wspólne

- *Klucz główny:* każda encja ma atrybut `id` typu `UNIQUEIDENTIFIER`.
  Przyjęto jednolity wariant także dla walut: `currencies.id` jest kluczem
  głównym, a `currencies.code` kluczem unikalnym, do którego odwołują się
  pola kodów walut.
- *Czas utworzenia i modyfikacji:* encje mają `created_at_utc`, a tam,
  gdzie aktualizacja jest uzasadniona, również `updated_at_utc`.
  Znaczniki czasu są zapisywane w UTC jako `DATETIME2(3)`;
  daty biznesowe, np. termin płatności, jako `DATE`.
- *Zakres organizacji:* dane należące do przedsiębiorstwa zawierają
  `organization_id`. Użytkownicy, banki, waluty i kursy są wspólne,
  a profile importu mogą być systemowe lub przypisane do organizacji.
- *Kwoty i kursy:* kwoty pieniężne mają typ `DECIMAL(19,4)`, kursy walut
  `DECIMAL(19,8)`, a kody walut `CHAR(3)`. Precyzję ilości, ocen dopasowania
  i długości pól tekstowych należy ustalić w projekcie fizycznym.
- *Integralność:* powiązania danych firmowych muszą wskazywać tę samą
  organizację. Zalecane są złożone klucze obce
  `(organization_id, foreign_id)` do kluczy unikalnych
  `(organization_id, id)` encji nadrzędnych.
- *Historia:* domyślnie nie stosuje się kaskadowego usuwania danych
  finansowych. Archiwizacja, cofnięcie rozliczenia i audyt zachowują historię.

W opisach pominięto powtarzanie wspólnych pól `id` i znaczników czasu.
Pole oznaczone jako opcjonalne może przyjmować `NULL`. Pozostałe szczegóły
obowiązkowości pól należy doprecyzować przed przygotowaniem migracji.
Relacja „jeden do wielu” dopuszcza brak rekordów podrzędnych, np. rachunek
bez transakcji. Encje techniczne Spring Batch i historia migracji Flyway
nie należą do poniższego katalogu.

== Diagram ogólny

Diagram przedstawia wszystkie encje pogrupowane w domeny. Szczegółowe
diagramy poszczególnych domen umieszczono w kolejnych podrozdziałach.

#erd("Assets/Entities/erd-overview.png", [Model logiczny FINOVA -- widok ogólny])

== Organizacja i dostęp

#erd-todo("Assets/Entities/erd-01-dostep.png", [Organizacja, użytkownicy i członkostwa])

#entity("E-01 -- Organizacja", "organizations",
  purpose: [Przedsiębiorstwo korzystające z systemu. Wyznacza granicę dostępu do danych finansowych i walutę bazową zestawień.],
  attributes: [`name` -- nazwa; `base_currency_code` -- waluta bazowa; `status` -- stan organizacji.],
  relations: [Jedna organizacja ma wiele członkostw, rachunków, kontrahentów, importów, uzgodnień, raportów i zdarzeń audytu. Należy do jednej waluty bazowej ze słownika.],
  rules: [Waluta bazowa musi istnieć w `currencies`. Odczyt i zapis danych organizacji wymagają weryfikacji członkostwa oraz roli użytkownika po stronie serwera.],
)

#entity("E-02 -- Użytkownik", "users",
  purpose: [Konto osoby korzystającej z aplikacji, niezależne od członkostwa w konkretnym przedsiębiorstwie.],
  attributes: [`email_normalized` -- znormalizowany adres e-mail; `auth_subject` -- identyfikator w systemie uwierzytelniania; `status` -- stan konta.],
  relations: [Użytkownik należy do wielu organizacji przez członkostwa. Może zlecać raporty, tworzyć alokacje, obsługiwać wyjątki i być wykonawcą zdarzeń audytowych.],
  rules: [Adres `email_normalized` jest unikalny. Rola należy do członkostwa, a nie globalnego konta. Znaczenie i unikalność `auth_subject` zależą od wyboru mechanizmu uwierzytelniania.],
)

#entity("E-03 -- Członkostwo w organizacji", "organization_memberships",
  purpose: [Powiązanie użytkownika z organizacją wraz z zakresem uprawnień w tej organizacji.],
  attributes: [`organization_id`, `user_id` -- powiązane encje; `role` -- rola; `status` -- stan członkostwa.],
  relations: [Każde członkostwo wskazuje jedną organizację i jednego użytkownika. Encja realizuje relację wiele do wielu między nimi.],
  rules: [Para `(organization_id, user_id)` jest unikalna. Role: `ORG_ADMIN`, `FINANCE_USER`, `VIEWER`. Odebranie dostępu zachowuje historię; zgodnie z UC-07 nie można odebrać organizacji ostatniego administratora.],
)

== Rachunki i waluty

#erd-todo("Assets/Entities/erd-02-rachunki-waluty.png", [Rachunki bankowe, salda i waluty])

#entity("E-04 -- Bank", "banks",
  purpose: [Wspólny słownik instytucji prowadzących rachunki bankowe przedsiębiorstw.],
  attributes: [`name` -- nazwa banku; `country_code` -- kod kraju; `bic` -- opcjonalny kod BIC.],
  relations: [Jeden bank może prowadzić wiele rachunków należących do różnych organizacji. Każdy rachunek wskazuje jeden bank.],
  rules: [Bank nie należy do pojedynczej organizacji. Brak kodu BIC nie wyklucza wpisu. Nie zakłada się unikalności samej nazwy banku.],
)

#entity("E-05 -- Rachunek bankowy", "bank_accounts",
  purpose: [Rachunek przedsiębiorstwa prowadzony w określonym banku i jednej walucie. Stanowi punkt odniesienia dla transakcji i sald.],
  attributes: [`organization_id`, `bank_id`; `name` -- nazwa rachunku; `account_identifier` -- numer lub inny identyfikator rachunku; `currency_code` -- waluta; `status` -- stan rachunku.],
  relations: [Rachunek należy do jednej organizacji, banku i waluty. Ma wiele transakcji, punktów salda oraz plików wyciągów.],
  rules: [Znormalizowany identyfikator jest unikalny w organizacji. W MVP transakcje mają walutę rachunku. Archiwizacja nie usuwa historii. Saldo wynika z punktu odniesienia i transakcji, a nie z dowolnie nadpisywanego pola.],
)

#entity("E-06 -- Punkt odniesienia salda", "account_balance_checkpoints",
  purpose: [Znana wartość salda rachunku na określony dzień, służąca do wyliczania późniejszych stanów środków.],
  attributes: [`organization_id`, `bank_account_id`; `balance_amount` -- kwota; `effective_date` -- dzień salda; `source_type` -- źródło; `import_file_id` -- opcjonalny plik źródłowy.],
  relations: [Punkt salda należy do jednego rachunku. Może wskazywać plik wyciągu, z którego pochodzi. Walutę dziedziczy z rachunku.],
  rules: [Źródło: `OPENING` lub `STATEMENT`. Proponuje się saldo na koniec wskazanego dnia. Dalsze obliczenie uwzględnia transakcje po tej dacie, bez ponownego doliczania operacji tego dnia. Reguła wyboru przy wielu punktach wymaga uzgodnienia.],
)

#entity("E-07 -- Waluta", "currencies",
  purpose: [Wspólny słownik walut używanych w rachunkach, fakturach, transakcjach i przeliczeniach.],
  attributes: [`code` -- kod ISO 4217; `name` -- nazwa; `fraction_digits` -- liczba cyfr części ułamkowej.],
  relations: [Waluta jest wskazywana przez wiele organizacji, rachunków, transakcji i faktur. W kursie występuje jako waluta bazowa albo kwotowana.],
  rules: [Kod jest unikalny. Odwołania przez `currency_code` i podobne pola wskazują `code`. Dokładność przechowywania kwot jest wspólna, a prezentacja i zaokrąglenia uwzględniają właściwości waluty.],
)

#entity("E-08 -- Kurs walutowy", "fx_rates",
  purpose: [Notowanie pozwalające przeliczać wartości między określoną parą walut na podstawie daty i źródła kursu.],
  attributes: [`base_currency_code`, `quote_currency_code` -- para; `rate_date` -- data notowania; `rate_value` -- kurs; `source` -- źródło.],
  relations: [Każdy kurs wskazuje dwie waluty ze słownika: bazową i kwotowaną. Kursy są wspólne dla organizacji.],
  rules: [Wartość kursu jest dodatnia. Para, data i źródło tworzą klucz unikalny. Proponowana interpretacja: jedna jednostka waluty bazowej odpowiada `rate_value` jednostkom waluty kwotowanej. Brak kursu blokuje przeliczenie danej wartości.],
)

== Import danych

#erd-todo("Assets/Entities/erd-03-import.png", [Import plików wyciągów i faktur])

#entity("E-09 -- Profil importu", "import_profiles",
  purpose: [Wersjonowana konfiguracja odczytu i mapowania plików bankowych lub plików faktur do modelu FINOVY.],
  attributes: [`organization_id` -- opcjonalny właściciel; `type` -- rodzaj danych; `format` -- format; `configuration_json` -- konfiguracja parsera; `version` -- wersja.],
  relations: [Jeden profil może służyć do obsługi wielu plików. Profil należy do organizacji albo jest systemowy, gdy właściciel nie jest wskazany.],
  rules: [Konfiguracja JSON podlega walidacji schematu. Organizacja może użyć własnego lub systemowego profilu. Proponuje się zachowanie użytych wersji, aby odtworzyć sposób przetwarzania wcześniejszych importów.],
)

#entity("E-10 -- Plik importu", "import_files",
  purpose: [Metadane przesłanego pliku i odnośnik do jego zawartości w prywatnym magazynie plików.],
  attributes: [`organization_id`, `bank_account_id` (opcjonalny), `import_profile_id`; `file_type`, `file_name`; `sha256` -- skrót; `storage_key` -- klucz pliku; `status` -- stan.],
  relations: [Plik należy do organizacji, wskazuje profil i ma wiele prób importu. Wyciąg wiąże się z rachunkiem i może być źródłem wielu transakcji oraz punktów salda.],
  rules: [Typy: `BANK_STATEMENT`, `INVOICE_CSV`. Wyciąg wymaga wskazania rachunku, import faktur nie musi go mieć. Skrót wspiera wykrywanie powtórzeń. `storage_key` nie jest publicznym adresem. Zakres deduplikacji plików i zapis rozmiaru wymagają doprecyzowania.],
)

#entity("E-11 -- Wykonanie importu", "import_runs",
  purpose: [Historia pojedynczej próby przetworzenia pliku, obejmująca przebieg i podsumowanie wyniku.],
  attributes: [`organization_id`, `import_file_id`; `status`; `read_count`, `insert_count`, `duplicate_count`, `error_count` -- liczniki; `started_at_utc`, `finished_at_utc` -- czas wykonania.],
  relations: [Każda próba dotyczy jednego pliku i może mieć wiele błędów. Jeden plik może mieć wiele prób przetwarzania.],
  rules: [Liczniki nie są ujemne. Czas zakończenia pozostaje pusty podczas pracy. Ponowienie nie może powielać danych finansowych. Encja jest historią domenową, odrębną od technicznych tabel Spring Batch.],
)

#entity("E-12 -- Błąd importu", "import_errors",
  purpose: [Informacja diagnostyczna o niepoprawnym rekordzie lub polu wykrytym podczas konkretnej próby importu.],
  attributes: [`organization_id`, `import_run_id`; `row_number` -- numer wiersza; `field_name` -- pole; `error_code` -- kod błędu; `message` -- opis.],
  relations: [Błąd należy do jednej próby importu. Jedna próba może zawierać wiele błędów, również kilka dla jednego wiersza.],
  rules: [Komunikat powinien umożliwiać poprawienie danych bez ujawniania sekretów i pełnej zawartości pliku. Dla błędów całego pliku trzeba ustalić możliwość braku numeru wiersza i nazwy pola. Liczba błędów nie musi równać się liczbie odrzuconych rekordów.],
)

== Transakcje i faktury

#erd-todo("Assets/Entities/erd-04-transakcje-faktury.png", [Transakcje, kontrahenci i faktury])

#entity("E-13 -- Transakcja bankowa", "bank_transactions",
  purpose: [Znormalizowana operacja z wyciągu bankowego, zwiększająca albo zmniejszająca saldo rachunku.],
  attributes: [`organization_id`, `bank_account_id`, `import_file_id`; `source_reference` -- referencja banku; `booking_date`, `value_date` -- daty; `amount`, `currency_code`; `description` -- opis; `dedupe_key` -- klucz deduplikacji.],
  relations: [Transakcja należy do rachunku i pochodzi z pliku importu. Może mieć wiele alokacji, kandydatów dopasowania i wyjątków uzgadniania.],
  rules: [Kwota dodatnia oznacza wpływ, ujemna wydatek. Waluta odpowiada rachunkowi. Referencję źródłową można uznać za klucz unikalny tylko wtedy, gdy profil gwarantuje jej stabilność; słabsze podobieństwo wymaga weryfikacji.],
)

#entity("E-14 -- Kontrahent", "counterparties",
  purpose: [Podmiot, z którym przedsiębiorstwo rozlicza należności wynikające z faktur.],
  attributes: [`organization_id`; `name` -- nazwa; `tax_id` -- opcjonalny identyfikator podatkowy; `external_reference` -- referencja zewnętrzna.],
  relations: [Kontrahent należy do jednej organizacji i może być wskazany na wielu fakturach.],
  rules: [Sama nazwa nie jest kluczem unikalnym. Łączenie rekordów wymaga wiarygodnego identyfikatora oraz uzgodnionego zakresu jego unikalności. Dane tego samego podmiotu w różnych organizacjach pozostają rozdzielone.],
)

#entity("E-15 -- Faktura", "invoices",
  purpose: [Dokument należności przedsiębiorstwa wobec kontrahenta. Przechowuje kwotę zobowiązania kontrahenta i termin płatności.],
  attributes: [`organization_id`, `counterparty_id`; `number` -- numer; `issue_date`, `due_date` -- daty; `currency_code`, `gross_amount` -- waluta i kwota brutto; `document_status` -- stan dokumentu.],
  relations: [Faktura należy do organizacji i kontrahenta. Może mieć wiele pozycji, alokacji płatności, kandydatów dopasowania i wyjątków.],
  rules: [Kwota brutto jest dodatnia. Numer jest unikalny w ustalonym zakresie wystawcy/organizacji. Status dokumentu jest odrębny od wyliczanego stanu płatności. Przy aktywnych alokacjach blokuje się istotne zmiany kwoty i waluty. MVP zakłada faktury należnościowe.],
)

#entity("E-16 -- Pozycja faktury", "invoice_items",
  purpose: [Szczegółowy składnik kwoty faktury, np. towar, usługa lub zbiorcza pozycja importowana z CSV.],
  attributes: [`organization_id`, `invoice_id`; `description` -- opis; `quantity` -- ilość; `unit_price` -- cena jednostkowa; `line_total` -- wartość pozycji.],
  relations: [Pozycja należy do jednej faktury. Faktura może nie mieć pozycji, jeżeli ewidencja obejmuje wyłącznie dane nagłówkowe.],
  rules: [Gdy zapisuje się pełne pozycje, ich suma musi być zgodna z kwotą faktury według uzgodnionej reguły zaokrągleń. Znaczenie cen netto/brutto wymaga ustalenia; model nie opisuje pełnego rozliczenia podatków. Encja jest opcjonalna w MVP.],
)

== Rozliczanie płatności

#erd-todo("Assets/Entities/erd-05-rozliczanie.png", [Alokacje płatności i uzgadnianie])

#entity("E-17 -- Alokacja płatności", "payment_allocations",
  purpose: [Przypisanie określonej części wpływu bankowego do konkretnej faktury. Jest właściwym zapisem rozliczenia finansowego.],
  attributes: [`organization_id`, `bank_transaction_id`, `invoice_id`; `allocated_amount` -- kwota; `status`; `created_by_user_id` -- autor; `reversed_at_utc` -- opcjonalny czas cofnięcia.],
  relations: [Alokacja łączy jedną transakcję z jedną fakturą. Wiele alokacji realizuje relację wiele do wielu: wpłata na kilka faktur lub kilka wpłat na jedną fakturę.],
  rules: [Kwota jest dodatnia. Tylko `ACTIVE` pomniejsza należność i wolną kwotę wpływu. Waluty muszą być zgodne. Sumy aktywnych alokacji nie mogą przekroczyć kwoty faktury ani wpływu. Cofnięcie nadaje `REVERSED` i zapisuje czas oraz audyt, bez usuwania rekordu.],
)

#entity("E-18 -- Wykonanie uzgadniania", "reconciliation_runs",
  purpose: [Historia uruchomienia algorytmu dopasowującego wpływy do faktur dla organizacji i okresu.],
  attributes: [`organization_id`; `period_from`, `period_to` -- zakres; `status`; `matched_count`, `candidate_count` -- liczniki; `started_at_utc`, `finished_at_utc` -- czas wykonania.],
  relations: [Wykonanie należy do organizacji i może utworzyć wiele kandydatów dopasowania.],
  rules: [Początek okresu nie może następować po końcu. Proponuje się automatyczne zatwierdzenie wyłącznie jednoznacznego, dokładnego dopasowania 1:1; przypadki częściowe i niejednoznaczne wymagają decyzji użytkownika.],
)

#entity("E-19 -- Kandydat dopasowania", "matching_candidates",
  purpose: [Propozycja powiązania transakcji z fakturą wraz z uzasadnieniem wskazania przez algorytm.],
  attributes: [`organization_id`, `reconciliation_run_id`, `bank_transaction_id`, `invoice_id`; `score` -- ocena; `reason_code` -- uzasadnienie; `status` -- stan propozycji.],
  relations: [Kandydat należy do jednego wykonania uzgadniania i wskazuje jedną transakcję oraz jedną fakturę. Ta sama transakcja może mieć wielu kandydatów.],
  rules: [Propozycja nie zmienia rozrachunku. Dopiero utworzenie aktywnej alokacji wpływa na należność. Ocena ma charakter pomocniczy; jej skala wymaga ustalenia. Zatwierdzenie ponownie sprawdza aktualne kwoty i waluty.],
)

#entity("E-20 -- Wyjątek uzgadniania", "reconciliation_exceptions",
  purpose: [Sprawa wymagająca wyjaśnienia, związana z transakcją, fakturą lub ich relacją, np. niejednoznaczne rozliczenie.],
  attributes: [`organization_id`; `bank_transaction_id`, `invoice_id` -- powiązania opcjonalne; `reason_code`; `status`; `assigned_to_user_id` -- osoba obsługująca.],
  relations: [Wyjątek należy do organizacji i wskazuje transakcję, fakturę albo obie encje. Może być przypisany użytkownikowi uprawnionemu w tej organizacji.],
  rules: [Co najmniej jedno z pól transakcji i faktury jest wymagane, co wymusza ograniczenie `CHECK`. Stany: `OPEN`, `RESOLVED`. Zamknięcie sprawy samo w sobie nie tworzy płatności ani nie zmienia kwot alokacji.],
)

== Raportowanie i audyt

#erd-todo("Assets/Entities/erd-06-raporty-audyt.png", [Raporty i zdarzenia audytu])

#entity("E-21 -- Wykonanie raportu", "report_runs",
  purpose: [Zlecenie przygotowania raportu wraz z jego parametrami, stanem generowania i odnośnikiem do wyniku.],
  attributes: [`organization_id`, `requested_by_user_id`; `report_type`; `params_json` -- parametry; `status`; `generated_at_utc`; `storage_key` -- wynik; `fx_as_of_date` -- data wyceny walutowej.],
  relations: [Raport należy do jednej organizacji i jest zlecany przez użytkownika. Korzysta z jej danych finansowych oraz wspólnego słownika kursów.],
  rules: [Parametry obejmują okres, datę stanu i filtry. Data wyceny nie musi być datą publikacji kursu. Dla odtwarzalności należy utrwalić także użyte kursy i wersję lub stan danych; sam zestaw parametrów nie gwarantuje identycznego wyniku po zmianie danych.],
)

#entity("E-22 -- Zdarzenie audytu", "audit_events",
  purpose: [Trwały zapis operacji istotnej biznesowo, np. zmiany uprawnień, utworzenia alokacji albo jej cofnięcia.],
  attributes: [`organization_id`, `actor_user_id`; `entity_type`, `entity_id` -- obiekt operacji; `action` -- czynność; `event_data_json` -- szczegóły; `occurred_at_utc` -- czas zdarzenia.],
  relations: [Zdarzenie należy do organizacji i wskazuje wykonawcę. Para typu i identyfikatora opisuje obiekt z jednej z encji domenowych.],
  rules: [Rejestr jest dopisywany, bez edycji historii na poziomie aplikacji. Nie przechowuje danych uwierzytelniających. `entity_id` nie jest zwykłym kluczem obcym do wielu tabel naraz. Sposób oznaczania operacji systemowych wymaga uzgodnienia.],
)

#set text(size: 11pt)

== Najważniejsze relacje i reguły przekrojowe

=== Relacje wiele do wielu

- *Użytkownik -- organizacja:* encja pośrednia `organization_memberships`
  przechowuje rolę i stan dostępu. Jeden użytkownik może mieć inne role
  w różnych przedsiębiorstwach.
- *Transakcja -- faktura:* encja pośrednia `payment_allocations` przechowuje
  kwotę i stan przypisania. Prosta referencja do faktury w transakcji nie
  wystarczyłaby do obsługi wpłat zbiorczych i częściowych.

=== Wyznaczanie salda rachunku

Dla daty stanu wybiera się właściwy punkt salda nie późniejszy niż ta data.
Do jego kwoty dodaje się unikalne transakcje zaksięgowane po dniu punktu
i nie później niż w dniu stanu. Przyjęcie salda na koniec dnia zapobiega
ponownemu uwzględnieniu operacji już objętych punktem odniesienia.

Przykładowo: saldo 10 000 PLN na koniec 2 listopada oraz późniejsze operacje
+2 500 PLN, −180 PLN i +450 PLN dają 12 770 PLN. Wynik może zostać uznany
za zweryfikowany dopiero po sprawdzeniu kompletności danych. Brak punktu,
luka w wyciągach lub niezakończony import nie oznaczają salda równego zero.

=== Wyznaczanie rozliczenia faktury

Kwota zapłacona jest sumą alokacji o stanie `ACTIVE`, a pozostała należność
to kwota brutto pomniejszona o tę sumę. Stan `UNPAID` oznacza brak aktywnych
wpłat, `PARTIAL` częściową zapłatę, a `PAID` pełne pokrycie należności.
Przeterminowanie jest dodatkową informacją: występuje, gdy pozostała kwota
jest dodatnia, a termin płatności minął względem daty zestawienia.

Kontrola limitów i zapis alokacji muszą odbywać się w jednej transakcji
bazodanowej, z ochroną przed równoczesnym rozliczeniem tej samej kwoty.
Samo ograniczenie `CHECK` na dodatnią kwotę nie chroni sumy wielu rekordów.

=== Granice organizacji i wyjątki od wspólnych reguł

Złożone klucze obce chronią relacje między rachunkami, transakcjami,
fakturami, importami i rozliczeniami tej samej organizacji. Użytkownik
jest encją wspólną, więc samo wskazanie `user_id` nie potwierdza jego
uprawnienia w firmie. Trzeba dodatkowo sprawdzić członkostwo.
Podobnie profil importu musi należeć do firmy albo być profilem systemowym;
zwykły klucz obcy do profilu nie egzekwuje tego warunku.

== Encje a przypadki użycia

#{
  set text(size: 10pt)
  show table.cell: set par(justify: false)
  table(
    columns: (auto, 1fr),
    inset: 6pt,
    stroke: 0.5pt + luma(190),
    fill: (_, y) => if y == 0 { luma(238) } else { none },
    [*Przypadek użycia*], [*Wykorzystywane encje*],
    [UC-01 Dodanie rachunku i punktu salda], [E-04, E-05, E-06, E-07],
    [UC-02 Import wyciągu bankowego], [E-05, E-06, E-09, E-10, E-11, E-12, E-13],
    [UC-03 Import faktur należnościowych], [E-09, E-10, E-11, E-12, E-14, E-15, E-16],
    [UC-04 Automatyczne uzgodnienie], [E-13, E-15, E-17, E-18, E-19, E-20],
    [UC-05 Ręczne przypisanie / cofnięcie alokacji], [E-13, E-15, E-17, E-20, E-22],
    [UC-06 Dashboard i raport wielowalutowy], [E-05, E-07, E-08, E-13, E-15, E-21],
    [UC-07 Zarządzanie członkami organizacji], [E-01, E-02, E-03, E-22],
  )
}

== Decyzje wymagające uzgodnienia

Poniższe punkty odróżniają propozycję modelu od ostatecznej specyfikacji.
Nie rozstrzygają automatycznie rozbieżności w istniejących wymaganiach.

+ *Klucz waluty:* przyjęto `id` jako klucz główny oraz unikalny `code`.
  Alternatywą jest `code` jako klucz główny słownika walut; wybrany
  wariant trzeba zachować spójnie w diagramie i migracjach.
+ *Zakres faktur i pozycje:* potwierdzić faktury należnościowe w MVP,
  potrzebę `invoice_items`, znaczenie cen i zakres unikalności numeru faktury.
+ *Saldo:* ustalić pierwszeństwo i unikalność punktów salda oraz sposób
  rejestrowania luk i rozbieżności. Obecny wyjątek uzgadniania wymaga
  faktury lub transakcji, więc nie obejmuje samodzielnej rozbieżności salda
  rachunku bez dodatkowej decyzji projektowej.
+ *Deduplikacja i import:* ustalić wiarygodne referencje dla każdego
  profilu, zakres skrótu pliku, cykl statusów i znaczenie liczników błędów.
  Dla pełnej identyfikowalności importowanych faktur rozważyć jawne
  powiązanie faktury z plikiem lub wierszem importu; model go nie zawiera.
+ *Automatyczne płatności częściowe:* UC-04 dopuszcza automatyczną
  alokację częściową, natomiast opis encji E-18 proponuje automatyczne
  zatwierdzanie tylko dokładnych dopasowań 1:1. Model danych obsłuży oba
  warianty, ale reguła działania wymaga jednej wspólnej decyzji.
+ *Cofanie alokacji:* UC-05 mówi o usunięciu alokacji. Model zachowuje
  rekord ze stanem `REVERSED` ze względu na wymaganie zachowania historii;
  opis UC-05 warto do tego dostosować.
+ *Uwierzytelnianie i automaty:* ustalić sposób logowania oraz reprezentację
  wykonawcy operacji systemowych w alokacjach i audycie. Nie należy
  wymuszać fikcyjnego użytkownika bez jawnej decyzji.
+ *Odtwarzalność raportów:* określić sposób utrwalania użytych kursów
  i stanu danych. Wybrać regułę kursu oraz politykę zaokrągleń.

== Źródła

- `UseCase.typ` -- przypadki użycia UC-01--UC-07.
- `Zarys.typ` -- zakres i założenia systemu.
- Diagramy encji: dokument w Lucid (link do uzupełnienia), eksporty PNG
  w katalogu `Assets/Entities/`.
