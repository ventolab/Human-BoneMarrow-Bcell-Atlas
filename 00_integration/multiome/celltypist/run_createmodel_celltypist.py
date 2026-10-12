import scanpy as sc
import celltypist
import pandas as pd
import fire

def run_celltypist(adata_path, celltype, output_name, normalise=False):

  ncells=2500

  adata = sc.read_h5ad(adata_path)

  if normalise:
      sc.pp.normalize_total(adata, target_sum=1e4)
      sc.pp.log1p(adata)

  sampled_cell_index = celltypist.samples.downsample_adata(adata, mode = 'each', n_cells = ncells, by = celltype, return_index = True)

  print(f"Number of downsampled cells for training: {len(sampled_cell_index)}")

  new_model = celltypist.train(adata[sampled_cell_index], labels = celltype, n_jobs = 2, feature_selection = True, use_GPU = True)

  new_model.write(output_name)


if __name__ == '__main__':
  fire.Fire(run_celltypist)
  
