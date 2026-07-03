/*
VMO 2025 - SuperSmartMarket
utiliser .read <fichier>
ou sqlite fichier_de_bdd < nom_duscript.sql >
*/
.trace off

.print "Vidage d eventuelles tables déjà existantes"

drop table t_ref_calendrier; 
drop table t_ref_client;
drop table t_ref_employe;
drop table t_ref_produit;
drop table t_fac_vente;
drop table t_fac_detail_vente;
drop table t_fac_logs;

drop table t_int__calendrier;
drop table t_int__clients;
drop table t_int__employe;
drop table t_int__produits;
drop table t_int__vente_detail;
drop table t_int__logs;

.print "Création des tables"

CREATE TABLE t_ref_calendrier (
	id_calendrier INTEGER PRIMARY KEY AUTOINCREMENT 
	,id_ext INTEGER
	,date_typee DATETIME UNIQUE
	,nom_mois TEXT
	,trimestre TEXT	
);

CREATE TABLE t_ref_client (
	id_client INTEGER PRIMARY KEY AUTOINCREMENT 
	,id_ext TEXT UNIQUE
	,date_inscription INTEGER
	,FOREIGN KEY(date_inscription) REFERENCES t_ref_calendrier(id_calendrier)
);

CREATE TABLE t_ref_employe (
	id_employe INTEGER PRIMARY KEY AUTOINCREMENT 
	,id_ext TEXT
	,credentials TEXT
	,prenom TEXT
	,nom TEXT
	,date_debut INTEGER
	,mdp TEXT
	,email TEXT
	,FOREIGN KEY(date_debut) REFERENCES t_ref_calendrier(id_calendrier)
);

CREATE UNIQUE INDEX uniq_emp1 ON t_ref_employe(prenom,nom,date_debut);

CREATE TABLE t_ref_produit (
	id_produit INTEGER PRIMARY KEY AUTOINCREMENT 
	,ean TEXT UNIQUE
	,category TEXT
	,rayon TEXT
	,libelle TEXT
	,prix NUMERIC
);

CREATE UNIQUE INDEX uniq_prod1 ON t_ref_produit(ean,libelle,prix);

CREATE TABLE t_fac_vente (
	id_vente INTEGER PRIMARY KEY AUTOINCREMENT 
	,id_client INTEGER  NOT NULL
	,date_achat INTEGER  NOT NULL
	,id_ticket TEXT  NOT NULL
	,FOREIGN KEY(id_client) REFERENCES t_ref_client(id_client)
	,FOREIGN KEY(date_achat) REFERENCES t_ref_calendrier(id_calendrier)
);

CREATE UNIQUE INDEX uniq_vts1 ON t_fac_vente(id_client,date_achat,id_ticket);

CREATE TABLE t_fac_detail_vente (
	id_detail_vente INTEGER PRIMARY KEY AUTOINCREMENT
	,id_vente INTEGER NOT NULL
	,id_produit INTEGER NOT NULL
	,id_employe INTEGER NOT NULL
	,quantite_produit INTEGER
	,FOREIGN KEY(id_produit) REFERENCES t_ref_produit(id_produit)
	,FOREIGN KEY(id_vente) REFERENCES t_fac_vente(id_vente)
	,FOREIGN KEY(id_employe) REFERENCES t_ref_employe(id_employe)
);

CREATE UNIQUE INDEX uniq_dtl_vts1 ON t_fac_detail_vente(id_produit,id_employe,id_vente);

CREATE TABLE t_fac_logs (
	id_log INTEGER PRIMARY KEY AUTOINCREMENT
	,id_user TEXT
	,date DATETIME
	,action TEXT
	,table_insert TEXT
	,id_ligne TEXT
	,champs TEXT
	,detail TEXT
);

CREATE TABLE t_int__calendrier (
	date TEXT
	,annee TEXT
	,mois TEXT
	,Jour TEXT
	,mois_nom TEXT
	,annee_mois TEXT
	,jour_semaine TEXT
	,trimestre TEXT
);

CREATE TABLE t_int__clients (
	"CUSTUMER_ID" TEXT
	,"date_inscription" TEXT
);

CREATE TABLE t_int__employe (
	id_employe TEXT
	,employe TEXT
	,prenom TEXT
	,nom TEXT
	,date_debut TEXT
	,hash_mdp TEXT
	,mail TEXT
);

CREATE TABLE t_int__produits (
	"EAN" TEXT
	,"categorie" TEXT
	,"Rayon" TEXT
	,"Libelle_produit" TEXT
	,"prix" TEXT
);

CREATE TABLE t_int__vente_detail (
	"ID_BDD"  TEXT
	,"CUSTOMER_ID" TEXT
	,"id_employe" TEXT
	,"EAN" TEXT
	,"Date achat" TEXT
	,"ID ticket" TEXT
);

CREATE TABLE t_int__logs (
	id_user TEXT
	,date TEXT
	,action TEXT
	,table_insert TEXT
	,id_ligne TEXT
	,champs TEXT
	,detail TEXT
	,"Unnamed: 7" TEXT
);


--import des données
.print "Import des données"

.import --csv --skip 1 "calendrier.csv" t_int__calendrier
.import --csv --skip 1 "clients.csv" t_int__clients
.import --csv --skip 1 "employe.csv" t_int__employe
.import --csv --skip 1 "produits.csv" t_int__produits
.import --csv --skip 1 "vente_detail.csv" t_int__vente_detail
.import --csv --skip 1 "extract_logs.csv" t_int__logs

-- garnissage des tables
.print "Garnissage des tables"

insert into t_ref_calendrier (id_ext,date_typee,nom_mois,trimestre)
select distinct
	cast(a.date as integer) id_ext
	,date('1900-01-01','+'||a.date||' days', '-2 days') id_ext
	,mois_nom
	,trimestre
from t_int__calendrier a
;

insert into t_ref_client(id_ext,date_inscription)
with client_rich as (
	select 
		date(a."date_inscription") date_inscription
		,"CUSTUMER_ID" id_ext
	from t_int__clients a
)
select 
	a.id_ext
	,b.id_calendrier date_inscription
from client_rich a
	inner join t_ref_calendrier b on (
		date_inscription = b.date_typee
	)
;
	
insert into t_ref_employe(id_ext,credentials,prenom,nom,date_debut,mdp,email)
select
	a.id_employe id_ext
	,a.employe credentials
	,a.prenom
	,a.nom
	,b.id_calendrier date_debut
	,a.hash_mdp
	,a.mail
from t_int__employe a
inner join t_ref_calendrier b on (
		date('1900-01-01','+'||a.date_debut||' days', '-2 days') = b.date_typee
	)
;

insert into t_ref_produit(ean,category,rayon,libelle,prix)
select 
	a."EAN" ean
	,a."categorie" category
	,a."Rayon" rayon
	,a."Libelle_produit" libelle
	,a."prix" prix
from t_int__produits a
;

insert into t_fac_vente(id_client,date_achat,id_ticket)
select distinct
	b.id_client
	,e.id_calendrier date_achat
	,trim(a."ID ticket") id_ticket
from t_int__vente_detail a
	inner join t_ref_client b on (a."CUSTOMER_ID"=b.id_ext)
	inner join t_ref_employe d on (d.id_ext=a."id_employe")
	inner join t_ref_calendrier e on (date('1900-01-01','+'||a."Date achat"||' days', '-2 days') = e.date_typee)
;

insert into t_fac_detail_vente(id_vente,id_produit,quantite_produit,id_employe)
select 
	f.id_vente
	,c.id_produit
	,count(*) quantite_produit
	,d.id_employe
from t_int__vente_detail a
	inner join t_ref_client b on (a."CUSTOMER_ID"=b.id_ext)
	inner join t_ref_produit c on (c.ean=a."EAN")
	inner join t_ref_employe d on (d.id_ext=a."id_employe")
	inner join t_ref_calendrier e on (date('1900-01-01','+'||a."Date achat"||' days', '-2 days') = e.date_typee)
	inner join t_fac_vente f on (f.id_ticket=a."ID ticket" and f.id_client = b.id_client)
group by f.id_vente
	,c.id_produit
	,d.id_employe
;

insert into t_fac_logs (id_user,date,action,table_insert,id_ligne,champs,detail)
select 
	id_user
	,date('1900-01-01','+'||a.date||' days', '-2 days') date
	,action
	,table_insert
	,id_ligne
	,champs
	,detail
from t_int__logs a
;

--contrôles des volumes
.print "Contrôle des volumes:"

.mode box

.print "t_int__calendrier:"
select count(*) from t_int__calendrier;

.print "t_int__clients:"
select count(*) from t_int__clients;

.print "t_int__employe:"
select count(*) from t_int__employe;

.print "t_int__produits:"
select count(*) from t_int__produits;

.print "t_int__vente_detail:"
select count(*) from t_int__vente_detail;

.print "t_int__logs:"
select count(*) from t_int__logs;

.print "t_ref_calendrier:"
select count(*) from t_ref_calendrier;

.print "t_ref_client:"
select count(*) from t_ref_client;

.print "t_ref_employe:"
select count(*) from t_ref_employe;

.print "t_ref_produit:"
select count(*) from t_ref_produit;

.print "t_fac_vente:"
select count(*) from t_fac_vente;

.print "t_fac_detail_vente:"
select count(*) from t_fac_detail_vente;

.print "t_fac_logs:"
select count(*) from t_fac_logs;

--extraction des informations
.print "Extraction des informations"

.output rapport_super_smart_market.txt

.print "le chiffre d’affaires total pour le 14 août (275 186,59€ ou 284 243,88€)"
select 
	round(sum(cast (b.prix as real)*cast (a.quantite_produit as real)),2) chiffre_affaires
from t_fac_detail_vente a
	inner join t_ref_produit b on (a.id_produit=b.id_produit)
;

.print "le chiffre d’affaires par client pour le top 10 des clients"
select 
	row_number() over (order by sum(cast (b.prix as real)*cast (a.quantite_produit as real)) desc) classement
	,round(sum(cast (b.prix as real)*cast (a.quantite_produit as real)),2) chiffre_affaires
	,d.id_ext
from t_fac_detail_vente a
	inner join t_ref_produit b on (a.id_produit=b.id_produit)
	inner join t_fac_vente c on (c.id_vente=a.id_vente)
	inner join t_ref_client d on (c.id_client=d.id_client)
group by d.id_ext
order by round(sum(cast (b.prix as real)*cast (a.quantite_produit as real)),2) desc
LIMIT 10
;

.print "la part de chiffre d’affaires encaissé par employé."
    
select 
	row_number() over (order by sum(cast (b.prix as real)*cast (a.quantite_produit as real)) desc) classement
	,round(sum(cast (b.prix as real)*cast (a.quantite_produit as real)),2) chiffre_affaires
	,c.prenom||' '||c.nom employe
from t_fac_detail_vente a
	inner join t_ref_produit b on (a.id_produit=b.id_produit)
	inner join t_ref_employe c on (a.id_employe=c.id_employe)
group by c.prenom||' '||c.nom
order by round(sum(cast (b.prix as real)*cast (a.quantite_produit as real)),2) desc
LIMIT 10
;

.output

--Analyse du problème du 15 Août
.output rapport_probleme_15_aout.txt
.print "Analyse du problème du 15 Août"

.print "Operations des logs"
select 
	a.date date_operations
	, count(*) nombre_operations
from t_fac_logs a 
group by a.date
;

.print "On trouve des operations effectuees lors du 15 Août. On peut supposer que c est la cause du changement de CA."

.print "En effet des ventes ont été insérées ce jour là. Or il n y avait pas de vente un jour férié. Ceci confirme notre hypothèse."
select 
	action
	, table_insert
	, id_user
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
group by 
	action
	, table_insert
	, id_user
;

.print "Lorsquon étudie, on repère des champs qui se répète"

select 
	*
from t_fac_logs a 
where a.date = date('2024-08-15') 
LIMIT 10
;

.print "En réalité, un utilisateur a inséré 1379 lignes dans la table des ventes. Nous proposons detudier ces lignes pour comprendre pour quelle raison elle ont ete inserées"
select 
	action
	, table_insert
	, id_user
	,champs
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
group by 
	action
	, table_insert
	, id_user
	,champs
;

.print "l utilisateur semble inconnu des employee tandis que tous les utilisateurs sont connus"
select 
	distinct
	a.date
	,b.prenom
	,b.nom 
from t_fac_logs a
 left outer join t_ref_employe b on a.id_user = b.id_ext 
order by a.date desc, b.nom
;

.print "On étudies, champs par champ, les domaines de valeurs."

.print "On suppose ici que le champs employee n est pas liée particulièrement. Aucun employee ne ressort en plus."
select 
	action
	, table_insert
	, id_user
	,champs
	,detail
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
and champs = 'id_employe'
group by 
	action
	, table_insert
	, id_user
	,champs
	,detail
;

.print "Une seule date est a modifier, la journee du 14"
select 
	action
	, table_insert
	, id_user
	,champs
	,date('1900-01-01','+'||detail||' days', '-2 days') detail_date
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
and champs = 'Date'
group by 
	action
	, table_insert
	, id_user
	,champs
	,detail
;

.print "Aucun client ne semble sortir du lot."
select 
	action
	, table_insert
	, id_user
	,champs
	,detail
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
and champs = 'CUSTUMER_ID'
group by 
	action
	, table_insert
	, id_user
	,champs
	,detail
LIMIT 20
;

.print "Aucun produit en particulier"
select 
	action
	, table_insert
	, id_user
	,champs
	,detail
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
and champs = 'EAN'
group by 
	action
	, table_insert
	, id_user
	,champs
	,detail
LIMIT 20
;

.print "Aucun ticket en particulier non plus"
select 
	action
	, table_insert
	, id_user
	,champs
	,detail
	, count(*) 
from t_fac_logs a 
where a.date = date('2024-08-15') 
and champs = 'ID ticket'
group by 
	action
	, table_insert
	, id_user
	,champs
	,detail
LIMIT 20
;

.print "A ce stade nous savons qu un unique employé inconnu à injecté des ventes additionnelle le 15 août pour le 14 août. Il ne semble pas avoir voulu favoriser un client ou un employee en particulier. On emet ici l hypotèse qu il sagit en réalite de vente non comptabilisée avant la coupure. Pour le verifier on verifie si les ticket ajoutées le 15 étaient déjà la le 14."


.print "A priori, chaque ligne n a ete ajoutee ou modifiee qu une fois"
with ref_lignes as (
	select a.date date_ligne, a.id_ligne
	from t_fac_logs a 
	group by a.date, a.id_ligne
)

select 
	count(*) nombre_de_lignes
	,id_ligne
from ref_lignes
group by id_ligne
having count(*)>1
;

.print "Il semble qu il nexiste pas un couple ticket/employee sur deux jours differents"
drop table t_temp_view_logs;
create table t_temp_view_logs as 
with ref_lignes as (
        select a.date date_ligne, a.id_ligne
        from t_fac_logs a 
        group by a.date, a.id_ligne
)
select 
        date(date_ligne) date_insertion_ligne
        ,a.id_ligne identifiant_ligne
        ,b.detail customer_id
        ,c.detail date_ligne
        ,d.detail ean
        ,e.detail id_ticket
        ,f.detail id_employe
from ref_lignes a
        left outer join t_fac_logs b on (a.date_ligne=b.date and a.id_ligne=b.id_ligne and b.champs='CUSTUMER_ID')
        left outer join t_fac_logs c on (a.date_ligne=c.date and a.id_ligne=c.id_ligne and c.champs='Date')
        left outer join t_fac_logs d on (a.date_ligne=d.date and a.id_ligne=d.id_ligne and d.champs='EAN')
        left outer join t_fac_logs e on (a.date_ligne=e.date and a.id_ligne=e.id_ligne and e.champs='ID ticket')
        left outer join t_fac_logs f on (a.date_ligne=f.date and a.id_ligne=f.id_ligne and f.champs='id_employe')
;



select count(*) nb_lignes, ean, id_ticket,date_ligne
from t_temp_view_logs
group by ean, id_ticket,date_ligne having count(*)>1 order by ean LIMIT 20
;


.print "On prend trois exemples de tickets dont on vas comparer levolution du 14 au 15 août"

select 
	id_ticket
	,id_employe
	,customer_id
	,date_insertion_ligne
	,ean
from t_temp_view_logs
where id_ticket in ('t_3839','t_464','t_2711')
and id_ticket = 't_464'
order by 	
	id_ticket
	,id_employe
	,customer_id
	,date_insertion_ligne
	,ean
LIMIT 50
;


.print "Dans nos trois exemple il semble qu on ajoute des produits aux tickets. Est-ce que ces produits sont dun meme groupe?"

.print "Il semble que non"

with tableau_15_aout as (
	select 
		b.category
		,b.rayon
		,count(*) nombre_de_tickets
	from t_temp_view_logs a
		left outer join t_ref_produit b on a.ean = b.ean
	where a.date_insertion_ligne = date('2024-08-15')
	group by 		
		b.category
		,b.rayon
	order by 	
			b.category
		,b.rayon
), referentiel_produit as (
	select 
		distinct category, rayon
	from t_ref_produit
)

select 
	a.category
	,a.rayon
	,coalesce(b.nombre_de_tickets, 0) nombre_de_tickets
from referentiel_produit a
	left outer join tableau_15_aout b on (a.category=b.category and a.rayon=b.rayon)
;

.print "Est-ce que les tickets de caisse existaient tous ? Non, tous ont été ajoutés le 15."
with ref_lignes as (
        select a.date date_ligne, a.id_ligne
        from t_fac_logs a 
        group by a.date, a.id_ligne
), contenu_lignes_15 as (
        select 
               *
        from t_temp_view_logs
        where date_insertion_ligne = date('2024-08-15') 
), contenu_lignes_14 as (
        select 
                *
        from t_temp_view_logs
        where date_insertion_ligne = date('2024-08-14') 
), liste_tickets as (
	select 
		a.id_ticket
		,a.identifiant_ligne ligne_du_15
		,b.identifiant_ligne ligne_du_14
		,CASE
			when (b.identifiant_ligne is null and a.identifiant_ligne is not null and a.id_ticket is not null) then 'Nouveau ticket ajouté le 15'
			when (b.identifiant_ligne is not null and a.identifiant_ligne is not null and a.id_ticket is not null) then 'Ticket existant le 14 modifié' 
			when (b.identifiant_ligne is not null and a.identifiant_ligne is null and a.id_ticket is null) then 'Ajout sans ticket le 15' 
			when (b.identifiant_ligne is null and a.identifiant_ligne is not null and a.id_ticket is null) then 'Ajout sans ticket le 14'
			else 'autre cas'
		end analyse_data
	from contenu_lignes_14 a
		left outer join contenu_lignes_15 b on (
			a.customer_id=b.customer_id
			and a.id_ticket=b.id_ticket
			and a.id_employe=b.id_employe
			and a.ean=b.ean
		)
)

select 
	count(*)
	,analyse_data
from liste_tickets
group by analyse_data
order by count(*) desc
;

.output



with ref_lignes as (
	select distinct coalesce(id_ticket,'ticket_vide') id_ticket, ean, id_employe, customer_id
	from t_temp_view_logs a
), contenu_lignes_15 as (
        select *
        from t_temp_view_logs
        where date_insertion_ligne = date('2024-08-15') 
), contenu_lignes_14 as (
        select *
        from t_temp_view_logs
        where date_insertion_ligne = date('2024-08-14') 
), liste_tickets as (
	select 
		a.id_ticket
		,b.identifiant_ligne ligne_du_14
		,c.identifiant_ligne ligne_du_15
		,CASE
			when (b.identifiant_ligne is null and c.identifiant_ligne is not null) then 'Nouveau ticket ajouté le 15'
			when (b.identifiant_ligne is not null and c.identifiant_ligne is null) then 'Ticket ajouté le 14 sans infos le 15' 
			when (b.identifiant_ligne is not null and c.identifiant_ligne is not null) then 'Ticket ajouté le 14, modifié le 15'
			when (a.id_ticket='ticket_vide' and b.identifiant_ligne is not null and c.identifiant_ligne is null) then 'Ticket vide ajouté le 14'
			when (a.id_ticket='ticket_vide' and b.identifiant_ligne is null and c.identifiant_ligne is not null) then 'Ticket vide ajouté le 15'			
			else 'autre cas'
		end analyse_data
	from ref_lignes a
		left outer join contenu_lignes_14 b on (a.id_ticket=coalesce(b.id_ticket,'ticket_vide') and a.ean=b.ean and a.id_employe=b.id_employe and a.customer_id=b.customer_id)
		left outer join contenu_lignes_15 c on (a.customer_id=c.customer_id and a.id_ticket=coalesce(c.id_ticket,'ticket_vide') and a.id_employe=c.id_employe and a.ean=c.ean)
)
select 
	count(*)
	,analyse_data
from liste_tickets
group by analyse_data
order by count(*) desc
;



with ref_lignes as (
	select distinct coalesce(id_ticket,'ticket_vide') id_ticket, ean, id_employe, customer_id
	from t_temp_view_logs a
), contenu_lignes_15 as (
        select *
        from t_temp_view_logs
        where date_insertion_ligne = date('2024-08-15') 
), contenu_lignes_14 as (
        select *
        from t_temp_view_logs
        where date_insertion_ligne = date('2024-08-14') 
), liste_tickets as (
	select 
		a.id_ticket
		,b.identifiant_ligne ligne_du_14
		,c.identifiant_ligne ligne_du_15
		,CASE
			when (b.identifiant_ligne is null and c.identifiant_ligne is not null) then 'Nouveau ticket ajouté le 15'
			when (b.identifiant_ligne is not null and c.identifiant_ligne is null) then 'Ticket ajouté le 14 sans infos le 15' 
			when (b.identifiant_ligne is not null and c.identifiant_ligne is not null) then 'Ticket ajouté le 14, modifié le 15'
			when (a.id_ticket='ticket_vide' and b.identifiant_ligne is not null and c.identifiant_ligne is null) then 'Ticket vide ajouté le 14'
			when (a.id_ticket='ticket_vide' and b.identifiant_ligne is null and c.identifiant_ligne is not null) then 'Ticket vide ajouté le 15'			
			else 'autre cas'
		end analyse_data
	from ref_lignes a
		left outer join contenu_lignes_14 b on (
			a.id_ticket=coalesce(b.id_ticket,'ticket_vide') 
			and a.ean=b.ean 
			and a.id_employe=b.id_employe 
			and a.customer_id=b.customer_id
			)
		left outer join contenu_lignes_15 c on (
			a.customer_id=c.customer_id 
			and a.id_ticket=coalesce(c.id_ticket,'ticket_vide') 
			and a.id_employe=c.id_employe 
			and a.ean=c.ean
			)
)
select *
from liste_tickets
where analyse_data = 'autre cas'
;


select 
	count(*)
	,date_insertion_ligne
from t_temp_view_logs
group by date_insertion_ligne
;





