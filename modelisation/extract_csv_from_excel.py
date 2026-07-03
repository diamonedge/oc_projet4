# -*- coding: utf-8 -*-

import pandas as pd
import openpyxl
import csv

dossier_base="/home/vincent/workspace/open_classrooms_data_engineer/Projet 4/"
dossier_entrants=dossier_base+"Entrants/"
dossier_livrables=dossier_base+"modelisation/"


# Fichier excel des données etape 1
fichierExcel_path=dossier_entrants+"Copie+de+Extraction+cube+OLAP+-+14+aout+2024.xlsx"
feuilles=["Vente Détail","Produits","Clients","Calendrier","Employé"]
nom_fichiers_csv=["vente_detail.csv","produits.csv","clients.csv","calendrier.csv","employe.csv"]

with pd.ExcelFile(fichierExcel_path) as fichierExcel:
	for xl_sheet in fichierExcel.sheet_names:
		dataframe_per_sheet=pd.read_excel(fichierExcel, xl_sheet)
		dataframe_per_sheet.to_csv(dossier_livrables+nom_fichiers_csv[feuilles.index(xl_sheet)], sep=",", quoting=csv.QUOTE_NONNUMERIC, quotechar='"',index=False)

# Fichier excel des logs etape 2
fichierExcelLogs_path=dossier_entrants+"Logs.xlsx"
fichier_csv_output=dossier_livrables+"extract_logs.csv"

with pd.ExcelFile(fichierExcelLogs_path) as fichierExcel:
	for xl_sheet in fichierExcel.sheet_names:
		dataframe_per_sheet=pd.read_excel(fichierExcel, xl_sheet)
		dataframe_per_sheet.to_csv(fichier_csv_output, sep=",", quoting=csv.QUOTE_NONNUMERIC, quotechar='"',index=False)
