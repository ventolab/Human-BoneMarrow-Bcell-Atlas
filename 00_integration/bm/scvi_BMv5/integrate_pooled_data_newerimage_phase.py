#!/usr/bin/env python3

"""
A CLI tool for integrating pooled single-cell data using scVI.
"""

# Essential imports for CLI and environment setup
import os
import sys
import subprocess
import argparse
import json
import shlex
from typing import Optional, Dict, Any, List, Tuple, Union


def parse_args() -> argparse.Namespace:
    """
    Parse command line arguments.

    Returns
    -------
    argparse.Namespace
        Parsed arguments
    """
    parser = argparse.ArgumentParser(
        description="Integrate pooled single-cell RNA-seq data using scVI."
    )

    parser.add_argument("--input", required=True, help="Path to the pooled h5ad file")

    parser.add_argument(
        "--batch", required=True, help="Batch key in the AnnData object's obs"
    )

    parser.add_argument(
        "--output-dir",
        default=".",
        help="Directory to save output files (default: current directory)",
    )

    parser.add_argument(
        "--latent-dims",
        type=int,
        default=20,
        help="Number of latent dimensions for scVI (default: 20)",
    )

    parser.add_argument("--no-gpu", action="store_true", help="Disable GPU usage")

    parser.add_argument(
        "--cluster",
        action="store_true",
        help="Submit job to LSF cluster instead of running locally",
    )

    parser.add_argument(
        "--cluster-config",
        default=os.path.join(
            os.path.dirname(os.path.abspath(__file__)),
            "cluster_config2.json",  # Changed .yaml to .json
        ),
        help="Path to cluster configuration file",
    )

    parser.add_argument(
        "--use-env",
        action="store_true",
        help="Execute in the environment specified in env_config.yaml",
    )

    parser.add_argument(
        "--env-config",
        default=os.path.join(
            os.path.dirname(os.path.abspath(__file__)),
            "env_config2.json",  # Changed .yaml to .json
        ),
        help="Path to environment configuration file",
    )

    parser.add_argument(
        "--obscsv",
        default=None,
        help="Path to the obs csv file for subsetting",
    )

    return parser.parse_args()


def get_env_command(config_path: str, bind_paths: List[str]) -> str:
    """
    Read environment configuration and generate command prefix.

    Parameters
    ----------
    config_path : str
        Path to environment configuration file

    Returns
    -------
    str
        Command prefix to execute in the specified environment
    """
    try:
        with open(config_path, "r") as file:
            env_config = json.load(file)  # Changed from yaml.safe_load to json.load
    except FileNotFoundError:
        print(f"Error: Environment configuration file not found at {config_path}")
        sys.exit(1)
    except json.JSONDecodeError as e:  # Changed from yaml.YAMLError
        print(f"Error parsing JSON configuration: {e}")
        sys.exit(1)

    cmd_prefix = ""

    # Add module load command if specified
    if "setup" in env_config:
        cmd_prefix = env_config["setup"] + " && "

    if "singularity" in env_config:
        sing_cfg = env_config["singularity"]
        cmd = f"singularity exec"

        # Add GPU support if specified
        if sing_cfg.get("gpu", False):
            cmd += " --nv"

        # Add bind mounts
        for bind in sing_cfg.get("bind", []) + bind_paths:
            cmd += f" -B {bind}"

        # Add environment variables
        for key, value in sing_cfg.get("environment", {}).items():
            cmd += f" --env {key}={shlex.quote(str(value))}"

        # Add the image path
        cmd += f" {sing_cfg['image']}"

        return cmd_prefix + cmd

    return cmd_prefix  # Return module load command or empty string if no environment is configured


def submit_to_lsf(args: argparse.Namespace, config_path: str) -> None:
    """
    Submit the job to LSF cluster.

    Parameters
    ----------
    args : argparse.Namespace
        Command line arguments
    config_path : str
        Path to cluster configuration file
    """
    try:
        with open(config_path, "r") as file:
            cluster_config = json.load(file)
    except FileNotFoundError:
        print(f"Error: Cluster configuration file not found at {config_path}")
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"Error parsing JSON configuration: {e}")
        sys.exit(1)

    # Create log directory if it doesn't exist
    log_dir = os.path.dirname(cluster_config.get("e", ""))
    if log_dir and not os.path.exists(log_dir):
        os.makedirs(log_dir, exist_ok=True)

    # Build the current command without the --cluster flag
    current_command = ["python3", sys.argv[0]]
    skip_next = False
    for i, arg in enumerate(sys.argv[1:]):
        if skip_next:
            skip_next = False
            continue

        if arg == "--cluster":
            continue
        elif arg == "--cluster-config":
            skip_next = True
            continue
        elif arg == "--use-env":
            continue
        elif arg == "--env-config" and args.use_env:
            skip_next = True
            continue
        else:
            current_command.append(arg)

    # Format the command template with cluster configuration
    cmd_template = cluster_config.pop("command")
    shell_type = cluster_config.pop(
        "shell", "bash -l -c"
    )  # Default to bash -c if not specified

    # Replace placeholders in the command template directly using string replacement
    cmd = cmd_template
    for key, value in cluster_config.items():
        cmd = cmd.replace(f"{{cluster.{key}}}", str(value))

    # Prepare the command to execute
    exec_cmd = " ".join(shlex.quote(arg) for arg in current_command)

    # Add environment if requested
    if args.use_env:
        env_cmd = get_env_command(args.env_config, [args.input, args.output_dir])
        if env_cmd:
            exec_cmd = f"{env_cmd} {exec_cmd}"

    # Add login shell
    exec_cmd = f'{shell_type} "{exec_cmd}"'

    # Append the command to the bsub command
    cmd += " " + exec_cmd

    print(f"Submitting job to LSF with command:\n{cmd}")

    # Submit the job
    try:
        subprocess.run(cmd, shell=True, check=True)
        print("Job submitted successfully.")
    except subprocess.CalledProcessError as e:
        print(f"Error submitting job: {e}")
        sys.exit(1)

    sys.exit(0)


def check_environment_execution() -> None:
    """
    Check if the script should be executed in a specific environment and handle accordingly.
    """
    # Parse arguments
    args = parse_args()

    # If --cluster flag is specified, submit job to cluster
    if args.cluster:
        submit_to_lsf(args, args.cluster_config)
        sys.exit(0)  # Exit after submission

    # If --use-env is specified and we're running locally, execute in the environment
    if args.use_env:
        env_cmd = get_env_command(args.env_config)
        if env_cmd:
            # Reconstruct the command without --use-env
            cmd_parts = [sys.argv[0]]  # Just use script name without python interpreter
            skip_next = False
            for i, arg in enumerate(sys.argv[1:]):
                if skip_next:
                    skip_next = False
                    continue

                if arg == "--use-env":
                    continue
                elif arg == "--env-config":
                    skip_next = True
                    continue
                else:
                    cmd_parts.append(arg)

            # Build and execute the command using the container's python
            python_cmd = "python"  # Use container's default Python

            # If a specific python path is specified in config, use that
            try:
                with open(args.env_config, "r") as file:
                    env_config = json.load(file)
                    if (
                        "singularity" in env_config
                        and "python_path" in env_config["singularity"]
                    ):
                        python_cmd = env_config["singularity"]["python_path"]
            except:
                pass  # If any error occurs, stick with the default

            # Run the full command in bash with module load
            cmd_str = f"{python_cmd} {' '.join(shlex.quote(arg) for arg in cmd_parts)}"
            full_cmd = f"{env_cmd} {cmd_str}"
            cmd = f"bash -l -c {shlex.quote(full_cmd)}"

            print(f"Executing in environment: {cmd}")
            try:
                subprocess.run(cmd, shell=True, check=True)
            except subprocess.CalledProcessError as e:
                print(f"Error executing command: {e}")
                sys.exit(1)
            sys.exit(0)

    # If we get here, we're running in the current environment


# Run environment check before importing any specialized libraries
# This helps ensure imports happen in the right environment
if __name__ == "__main__":
    # First check if we need to run in a different environment
    check_environment_execution()

    # If we're here, it means we're running in the correct environment
    # Now we can safely import the specialized libraries
    import gc
    import scanpy as sc
    import pandas as pd
    import scvi
    import matplotlib.pyplot as plt
    import numpy as np
    import anndata
    from anndata import AnnData
    import joblib

    # Now define the functions that use these imports
    def run_mde(
        data: Union[np.ndarray, pd.DataFrame],
        n_neighbors: int = 15,
        random_state: int = 0,
        **kwargs: Any,
    ) -> Any:
        """
        Util to run :func:`pymde.preserve_neighbors` for visualization of scvi-tools embeddings.

        Parameters
        ----------
        data
            The data of shape (n_obs, k), where k is typically defined by one of the models
            in scvi-tools that produces an embedding (e.g., :class:`~scvi.model.SCVI`.)
        n_neighbors
            Number of nearest neighbors, if set to None, a sensible number will be chosen according
            to the number of observations in `data`.
        random_state
            Random seed passed to mde for reproducibility
        kwargs
            Keyword args to :func:`pymde.preserve_neighbors`
        Returns
        -------
        The pymde embedding, defaults to two dimensions.

        Notes
        -----
        This function is a modification of scvi.model.utils.mde().

        If you use this function in your research please cite:

        Agrawal, Akshay, Alnur Ali, and Stephen Boyd. "Minimum-distortion embedding." arXiv preprint arXiv:2103.02559 (2021).
        """
        try:
            import pymde
        except ImportError:
            raise ImportError("Please install pymde package via `pip install pymde`")

        if isinstance(data, pd.DataFrame):
            data = data.values

        device = "cuda"

        _kwargs = dict(
            embedding_dim=2,
            constraint=pymde.Standardized(),
            repulsive_fraction=0.5,
            verbose=False,
            device=device,
            n_neighbors=n_neighbors,
        )
        _kwargs.update(kwargs)

        pymde.seed(random_state)
        mde = pymde.preserve_neighbors(data, **_kwargs)

        return mde

    def mde_embed(mde: Any) -> np.ndarray:
        """
        Generate embedding from MDE object.

        Parameters
        ----------
        mde
            MDE object to embed

        Returns
        -------
        numpy.ndarray
            The MDE embedding
        """
        emb = mde.embed(verbose=False)
        emb = emb.cpu().numpy()
        return emb

    def load_and_preprocess(input_path: str, batch_key: str, obs_csv: str) -> AnnData:
        """
        Load and preprocess the AnnData object.

        Parameters
        ----------
        input_path : str
            Path to the input h5ad file
        obs_csv : str
            Path for the obs csv for subsetting
        batch_key : str
            Key for batch information

        Returns
        -------
        anndata.AnnData
            Preprocessed AnnData object
        """
        print(f"Loading data from {input_path}")
        adata = sc.read(input_path)

        print(f"Subsetting object using {obs_csv}")
        new_obs = pd.read_csv(obs_csv, index_col=0)
        adata.obs['Broad_Final_annotation_rev_add_finalrev'] = new_obs['Broad_Final_annotation_rev_add_finalrev']
        adata.obs['Final_annotation_rev_combined_v2_finalrev'] = new_obs['Final_annotation_rev_combined_v2_finalrev']
        adata.obs['Broad_Final_annotation_rev_add_finalrev'] = adata.obs['Broad_Final_annotation_rev_add_finalrev'].astype('category')
        adata.obs['Final_annotation_rev_combined_v2_finalrev'] = adata.obs['Final_annotation_rev_combined_v2_finalrev'].astype('category')
        adata = adata[adata.obs['Final_annotation_rev_combined_v2_finalrev'] != 'remove'].copy()

        print("Filtering doublets")
        adata = adata[~adata.obs.stringent_doublet].copy()
        adata.raw = adata

        print("Filtering cell cycle genes")
        adata = adata[:, ~adata.var["cc"]].copy()
        gc.collect()

        print("Selecting highly variable genes")
        sc.pp.highly_variable_genes(
            adata,
            flavor="seurat_v3",
            n_top_genes=5000,
            subset=True,
        )
 
        print("Change the batch column to category")
        adata.obs[batch_key] = adata.obs[batch_key].astype('category')

        print(f"Setting up AnnData for scVI using batch key: {batch_key}")
        scvi.model.SCVI.setup_anndata(
            adata,
            batch_key=batch_key,
            categorical_covariate_keys=["phase"],
            continuous_covariate_keys=["log1p_n_counts", "percent_mito"],
        )

        return adata

    def train_scvi_model(
        adata: AnnData, output_dir: str, n_latent: int = 20, use_gpu: bool = True
    ) -> Tuple[Any, AnnData]:
        """
        Train scVI model and save results.

        Parameters
        ----------
        adata : anndata.AnnData
            AnnData object to train on
        output_dir : str
            Directory to save outputs
        n_latent : int, optional
            Number of latent dimensions, by default 20
        use_gpu : bool, optional
            Whether to use GPU for training, by default True

        Returns
        -------
        tuple
            Trained model and updated AnnData object
        """
        arches_params: Dict[str, Any] = dict(
            n_layers=2,
            use_layer_norm="both",
            use_batch_norm="none",
            encode_covariates=True,
            dropout_rate=0.2,
        )

        print(f"Initializing scVI model with {n_latent} latent dimensions")
        vae = scvi.model.SCVI(adata, n_latent=n_latent, **arches_params)

        print("Training scVI model")
        vae.train(
            train_size=0.9,
            early_stopping_patience=45,
            max_epochs=400,
            batch_size=256,
            limit_train_batches=100,
        )

        # Save model
        model_path = os.path.join(output_dir, "scvi_model.pkl")
        print(f"Saving model to {model_path}")
        joblib.dump(vae, model_path)

        # Plot training progress
        elbo_plot_path = os.path.join(output_dir, "elbo_training.png")
        plt.figure(figsize=(10, 6))
        plt.plot(vae.history["elbo_train"])
        plt.title("Training ELBO")
        plt.xlabel("Epoch")
        plt.ylabel("ELBO")
        plt.savefig(elbo_plot_path)
        plt.close()

        # Get latent representation
        print("Extracting latent representation")
        adata.obsm["X_scvi"] = vae.get_latent_representation()

        # Save latent representation
        embed_path = os.path.join(output_dir, "Xscvi_embed.pkl")
        print(f"Saving embedding to {embed_path}")
        joblib.dump(adata.obsm["X_scvi"], embed_path)

        return vae, adata

    def generate_embeddings(adata: AnnData) -> AnnData:
        """
        Generate MDE and UMAP embeddings.

        Parameters
        ----------
        adata : anndata.AnnData
            AnnData object with scVI latent representation

        Returns
        -------
        anndata.AnnData
            AnnData object with added embeddings
        """
        print("Generating MDE embedding")
        mde_obj = run_mde(adata.obsm["X_scvi"])
        adata.obsm["X_mde"] = mde_embed(mde_obj)

        print("Computing neighborhood graph")
        sc.pp.neighbors(adata, use_rep="X_scvi")

        print("Generating UMAP embedding")
        sc.tl.umap(adata, min_dist=0.3)

        return adata

    def save_results(adata: AnnData, output_dir: str) -> None:
        """
        Save final processed AnnData object.

        Parameters
        ----------
        adata : anndata.AnnData
            AnnData object to save
        output_dir : str
            Directory to save outputs
        """
        print("Preparing final AnnData object")
        aux_ad = anndata.AnnData(
            X=adata.raw.X,
            obs=adata.obs,
            var=adata.raw.var,
            obsm=adata.obsm,
            obsp=adata.obsp,
            uns=adata.uns,
        )

        output_path = os.path.join(output_dir, "scautoqc_integrated.h5ad")
        print(f"Saving integrated data to {output_path}")
        aux_ad.write(output_path, compression="gzip")

        print("All processes completed successfully!")

    def run_integration() -> None:
        """Main function to run the integration workflow."""
        # Parse arguments again to get input parameters
        args = parse_args()

        # Create output directory if it doesn't exist
        os.makedirs(args.output_dir, exist_ok=True)

        # Load and preprocess data
        adata = load_and_preprocess(args.input, args.batch, args.obscsv)

        # Train model
        _, adata = train_scvi_model(
            adata, args.output_dir, n_latent=args.latent_dims, use_gpu=not args.no_gpu
        )

        # Generate embeddings
        adata = generate_embeddings(adata)

        # Save results
        save_results(adata, args.output_dir)

    # Run the integration workflow
    run_integration()
