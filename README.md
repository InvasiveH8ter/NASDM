# Nonindigenous Aquatic Species Distribution Modeling

## Overview

This repository contains a collection of geospatial analysis and species distribution modeling (SDM) scripts developed to support the assessment, mapping, and prediction of aquatic invasive species (AIS) across freshwater ecosystems.

The workflows integrate species occurrence records, remotely sensed environmental data, aquatic habitat characteristics, and machine learning approaches within a Species Distribution Modeling (SDM) framework to develop spatially explicit assessments of invasive species risk. Although SDM is the accepted terminology for this class of modeling approaches, invasive species are often non-equilibrium systems whose observed distributions may not reflect the full range of environmentally suitable habitats due to dispersal limitations, invasion history, introduction pathways, and ongoing range expansion. Consequently, model outputs should not be interpreted as predictions of current or future species distributions. Rather, they identify areas of relative environmental suitability and potential vulnerability to invasive species introduction, establishment, and spread. The primary objective is to provide a reproducible and adaptable framework for evaluating environmental relationships associated with aquatic invasive species and identifying areas that may warrant increased monitoring, surveillance, or management attention.

The scripts are designed to support research and resource management applications, including:

- Modeling the potential distribution of aquatic invasive species across lakes, rivers, and other freshwater systems.
- Integrating remotely sensed environmental predictors with aquatic habitat and ecological characteristics.
- Evaluating the relative contributions of different environmental predictor groups to model performance.
- Comparing alternative predictor treatments and modeling approaches.
- Generating spatial predictions that can help prioritize monitoring, surveillance, and management activities.
- Providing a reusable framework that can be adapted to additional invasive species, geographic regions, and environmental datasets.

The repository is actively developed as a research and analytical framework. Individual workflows and scripts may evolve as additional datasets, modeling approaches, and analytical capabilities are incorporated.

## Scientific Background

Aquatic invasive species can have substantial ecological and economic impacts on freshwater ecosystems. Their establishment and spread are influenced by a combination of environmental conditions, habitat characteristics, biological interactions, and human-mediated dispersal.

Understanding these relationships across large geographic areas is challenging because traditional field-based monitoring is spatially and temporally limited. Species distribution modeling provides an approach for combining available occurrence records with environmental information to estimate habitat suitability and identify areas with environmental conditions associated with species presence.

This repository explores the integration of several complementary data sources:

- **Species occurrence records:** Georeferenced observations of aquatic invasive species obtained from established biodiversity databases and monitoring programs.
- **Remote sensing-derived predictors:** Environmental information derived from satellite imagery and other remotely sensed datasets.
- **Aquatic habitat characteristics:** Lake and river attributes describing physical, chemical, and ecological conditions.
- **Aquatic vegetation characteristics:** Information describing vegetation abundance, diversity, growth forms, and habitat structure.
- **Machine learning models:** Statistical and computational approaches used to characterize relationships between species occurrences and environmental conditions.

An important component of this framework is the ability to evaluate how different environmental predictor groups contribute to model performance. Rather than relying exclusively on a single predictor configuration, the workflows allow alternative predictor treatments to be compared using consistent observations and replicate-specific model evaluations.

This provides an opportunity to investigate not only predictive performance, but also the ecological information contributed by different environmental data sources.

## Repository Contents

The repository is organized around the scripts, supporting resources, and documentation required to prepare environmental datasets, train species distribution models, and generate spatial predictions.

The primary components include:

| Component | Description |
|---|---|
| `notebooks/` | Jupyter Notebooks containing the primary analytical workflows and interactive modeling procedures. |
| `scripts/` | Supporting Python scripts for data preparation, spatial processing, predictor extraction, and model evaluation. |
| `data/` | Directory for input datasets and supporting spatial data, where applicable. |
| `predictors/` | Environmental predictor datasets and raster stacks used during model development. |
| `sdm_outputs/` | Model artifacts, evaluation results, and spatial prediction outputs. |
| `README.md` | General repository overview, background, and documentation. |
| `GETTING_STARTED.md` | Instructions for configuring the computational environment and executing the workflows. |

*Note: Directory names and contents may vary between individual project implementations. Large datasets, intermediate files, and generated model outputs may be maintained outside the GitHub repository.*

### Primary Analytical Components

The modeling workflows generally involve the following stages:

1. **Occurrence data preparation:** Acquisition, screening, and preparation of species occurrence records.
2. **Background data preparation:** Development of background observations representing available environmental conditions.
3. **Environmental data preparation:** Acquisition, processing, and integration of remotely sensed and aquatic habitat predictors.
4. **Predictor extraction:** Extraction of environmental information associated with occurrence and background locations.
5. **Model development:** Training and evaluation of alternative machine learning algorithms.
6. **Model comparison:** Assessment of predictive performance, feature importance, and the influence of alternative predictor configurations.
7. **Spatial prediction:** Application of trained models to environmental raster datasets to generate spatially continuous predictions.
8. **Output generation:** Export of model artifacts, evaluation summaries, and geospatial prediction products.

## Modeling Framework

The repository supports a flexible species distribution modeling framework using Python and the Scikit-learn ecosystem.

Depending on the analytical workflow, supported modeling approaches include:

- Maximum Entropy (MaxEnt)
- Random Forest
- Boosted Regression Trees
- Multilayer Perceptrons
- Gaussian Naive Bayes
- Ensemble models, including voting classifiers and stacked ensembles

Modeling workflows may incorporate repeated training and testing partitions, alternative predictor treatments, and model-specific evaluation procedures.

The framework is intended to facilitate comparisons among modeling approaches and environmental predictor configurations while maintaining consistency in the underlying occurrence and background observations.

Spatial prediction outputs are generated using the environmental predictor stacks associated with each modeling project.

## Computational Environment and Dependencies

The analytical workflows are primarily developed in Python and use a combination of geospatial processing, remote sensing, data analysis, and machine learning libraries.

### Core Software

- **Python:** Primary programming language.
- **Jupyter Notebook:** Interactive environment for executing and documenting analytical workflows.
- **Google Earth Engine (GEE):** Cloud-based geospatial processing platform used to access and process remotely sensed and environmental datasets.
- **Google Earth Engine Python API:** Provides programmatic access to Earth Engine functionality from Python.
- **Conda:** Environment and package management.

### Python Dependencies

The workflows use packages from the following ecosystems:

| Package | Primary functionality |
|---|---|
| `earthengine-api` | Accessing Google Earth Engine. |
| `geemap` | Interacting with and visualizing Earth Engine datasets in Python, where used. |
| `numpy` | Numerical operations and array processing. |
| `pandas` | Tabular data manipulation and analysis. |
| `geopandas` | Geospatial vector data processing. |
| `shapely` | Geometric operations. |
| `pyogrio` | Reading and writing vector geospatial datasets. |
| `rasterio` | Raster data processing and analysis. |
| `scikit-learn` | Machine learning model development and evaluation. |
| `scipy` | Scientific computing and statistical operations. |
| `matplotlib` | Data visualization. |
| `joblib` | Saving and loading trained model artifacts. |

Additional packages may be required depending on the specific notebook or supporting script being executed.

Refer to [GETTING_STARTED.md](GETTING_STARTED.md) for instructions on configuring the Python environment, installing dependencies, authenticating with Google Earth Engine, and executing the analytical workflows.

## Data Sources and External Resources

The modeling framework is designed to accommodate environmental and biological datasets from multiple sources.

Potential data sources include:

- [USGS Nonindigenous Aquatic Species (NAS) Database](https://nas.er.usgs.gov/)
- [Global Biodiversity Information Facility (GBIF)](https://www.gbif.org/)
- [Google Earth Engine Data Catalog](https://developers.google.com/earth-engine/datasets)
- State and federal aquatic habitat and hydrography datasets.
- Remotely sensed environmental products and derived ecological datasets.

Data availability, spatial coverage, resolution, and temporal characteristics will depend on the species and geographic region being modeled.

Users are responsible for reviewing the documentation, licensing, and citation requirements associated with individual datasets.

## Getting Started

Users interested in reproducing or adapting the analytical workflows should begin with:

**[GETTING_STARTED.md](GETTING_STARTED.md)**

This companion document provides instructions for:

- Obtaining the repository and organizing project files.
- Installing and configuring the required software and Python dependencies.
- Setting up and authenticating Google Earth Engine.
- Identifying species using the appropriate NAS species identifier (`nas_id`).
- Configuring project-specific variables and input data.
- Executing individual Jupyter Notebook cells and understanding common notebook controls.
- Saving and interpreting generated outputs.

The workflows are intended to be adaptable. Users should review the input data requirements, spatial reference systems, predictor definitions, and model configuration before applying the scripts to a new species or geographic region.

## Reproducibility and Adaptation

These scripts are provided to support reproducible ecological modeling and facilitate the application of consistent analytical procedures across species and geographic regions.

When adapting the workflows, users should consider the following:

- Occurrence records should be reviewed for spatial accuracy, duplication, sampling bias, and temporal relevance.
- Environmental predictors should be evaluated for spatial resolution, temporal alignment, missing data, and potential multicollinearity.
- Background sampling procedures should reflect the geographic and environmental extent relevant to the species being modeled.
- Model evaluation should account for potential spatial and sampling biases in occurrence data.
- Predictor importance should be interpreted in the context of model structure, environmental correlations, and the underlying ecological processes.
- Spatial predictions represent model-estimated suitability or relative environmental association, not confirmed species occupancy or establishment.

Model outputs should therefore be interpreted alongside available field observations, ecological knowledge, and independent validation data.

## Citation

If you use these scripts, workflows, or analytical methods in a scientific publication, please cite the repository and any associated publications describing the methodology.

**Recommended repository citation:**

> [AUTHOR(S)]. ([YEAR]). *Aquatic Invasive Species Distribution Modeling: Python scripts and geospatial analytical workflows*. GitHub repository. [REPOSITORY URL]. [DOI, IF AVAILABLE].

**Associated publication(s):**

[PLACEHOLDER: Insert the recommended manuscript citation(s), including author list, publication year, article title, journal, volume, pages, and DOI, when available.]

Please also cite the original data sources, software packages, and methodological publications relevant to your analysis.

## Acknowledgments

[PLACEHOLDER: Acknowledge contributing researchers, collaborators, agencies, funding sources, and institutions that supported the development of the workflows and underlying datasets.]

## License

[PLACEHOLDER: Specify the repository license and any relevant restrictions associated with third-party datasets or supporting resources.]

## Disclaimer

These scripts are provided as research and analytical tools. They are intended to support scientific investigation and do not constitute an official assessment or endorsement of species distributions by any particular agency or organization.

The authors make no guarantee regarding the suitability of generated predictions for any particular management or regulatory decision. Users are responsible for evaluating the assumptions, limitations, and applicability of the workflows to their specific research objectives.
