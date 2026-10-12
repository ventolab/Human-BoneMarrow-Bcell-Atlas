
import pandas as pd
import scanpy as sc
import numpy as np
from sklearn import mixture
from scipy import stats

class find_percentile_by_GMM:
    def __init__(self, PATH):
        self.PATH = PATH


    def clr_norm(self, data_df):
    
        for hto in data_df.columns.values:
            compensated_values = data_df.loc[:,hto].values + 1
            gmean = stats.gmean(compensated_values)
        #print(gmean)
        
        #hto_names = hto + "_clr"
        
            data_df.loc[:,hto] = np.log(np.true_divide(compensated_values, gmean))

        return data_df
    
    def find_percentile(self, PATH):
    
        # load protein h5ad data
        protein = sc.read(PATH)
        protein_sub = protein.to_df()

        # normalized for GMM
        protein_sub_clr = self.clr_norm(protein_sub)

        # load raw data again
        protein = sc.read(PATH)
        protein_sub = protein.to_df()

        hto_list = protein_sub_clr.columns.tolist()

        for i in hto_list:
            print(i)
            X = protein_sub_clr.loc[:,i].values[:, np.newaxis]

            gmm = mixture.GaussianMixture(2, random_state = 1).fit(X)
            labels = gmm.fit(X).predict(X)

            labels_name = i + "_labels"

            protein_sub[labels_name] = labels


        for i in hto_list:

            labels_name = i + "_labels"
            threshold1 = np.percentile(protein_sub[protein_sub[labels_name].isin([0])][i], 98)
            threshold2 = np.percentile(protein_sub[protein_sub[labels_name].isin([0])][i], 2)
            threshold3 = np.percentile(protein_sub[protein_sub[labels_name].isin([1])][i], 98)
            threshold4 = np.percentile(protein_sub[protein_sub[labels_name].isin([1])][i], 2)
            print(i, ": ", "cluster0 :", threshold1, ",", threshold2, "cluster1 :", threshold3, ",", threshold4)    


        return protein_sub
