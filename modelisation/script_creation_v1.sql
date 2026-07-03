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

drop table t_int__calendrier;
drop table t_int__clients;
drop table t_int__employe;
drop table t_int__produits;
drop table t_int__vente_detail;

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



--import des données
.print "Import des données"

.import --csv --skip 1 "calendrier.csv" t_int__calendrier
.import --csv --skip 1 "clients.csv" t_int__clients
.import --csv --skip 1 "employe.csv" t_int__employe
.import --csv --skip 1 "produits.csv" t_int__produits
.import --csv --skip 1 "vente_detail.csv" t_int__vente_detail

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
		a."date_inscription" date_inscription
		,"CUSTUMER_ID" id_ext
		,length(a."date_inscription") col_length
		,case
			when length(a."date_inscription") = 10 then substr(a."date_inscription",7,4)--22/12/2021
			when length(a."date_inscription") = 8 then substr(a."date_inscription",5,4) --7/9/2023
			when length(a."date_inscription") = 9 then substr(a."date_inscription",6,4) --24/8/2021
			else 'problem'
		end annee
		,case
			when length(a."date_inscription") = 10 then substr(a."date_inscription",4,2)--22/12/2021
			when length(a."date_inscription") = 8 then '0'||substr(a."date_inscription",3,1) --7/9/2023
			when length(a."date_inscription") = 9 and instr(a."date_inscription",'/') =3
				then '0'||substr(a."date_inscription",4,1) --24/8/2021
			when length(a."date_inscription") = 9 and instr(a."date_inscription",'/') =2
				then substr(a."date_inscription",3,2) --24/8/2021
			else 'problem'
		end mois
		,case
			when length(a."date_inscription") = 10 then substr(a."date_inscription",1,2)--22/12/2021
			when length(a."date_inscription") = 8 then '0'||substr(a."date_inscription",1,1) --7/9/2023
			when length(a."date_inscription") = 9 and instr(a."date_inscription",'/') =3
				then substr(a."date_inscription",1,2) --24/8/2021
			when length(a."date_inscription") = 9 and instr(a."date_inscription",'/') =2
				then '0'||substr(a."date_inscription",1,1) --24/8/2021
			else 'problem'
		end jour
	from t_int__clients a
)
select 
	a.id_ext
	,b.id_calendrier date_inscription
from client_rich a
	inner join t_ref_calendrier b on (
		date(a.annee||'-'||a.mois||'-'||a.jour) = b.date_typee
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

--extraction des informations
.print "Extraction des informations"

--.output rapport_super_smart_market.txt


--.print "Chiffre d'affaire total pour le 14 août"

select 
	cast (b.prix as real)*cast (a.quantite_produit as real) chiffre_affaires
from t_fac_detail_vente a
	inner join t_ref_produit b on (a.id_produit=b.id_produit)
;




