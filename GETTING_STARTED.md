### Step 1) Download GitHub Repository and Unzip
	
Remember where you put this because you need the folder path later!!!

### Step 2) Register for Google Earth Engine (Noncommercial Access)

The manuscript scripts use the Google Earth Engine (GEE) Python API to access and process remotely sensed environmental datasets. Before running the scripts, users must register for Earth Engine access and configure a Google Cloud project for noncommercial use.

**2.1 Register for Earth Engine access**

Navigate to the Google Earth Engine registration page.

Sign in using the Google account you intend to use for the analyses.

Follow the registration instructions and select Noncommercial use.

Complete the eligibility questionnaire and project registration process.

Once registration is complete, you should be able to access the Google Earth Engine Code Editor.

For additional information, see Google's Earth Engine access documentation.

**2.2 Create and register a Google Cloud project**

Earth Engine now requires a Google Cloud project to manage API access. This applies to both noncommercial and commercial users.

During the registration process:

Create a new Google Cloud project or select an existing project.

Register the project for noncommercial Earth Engine use.

Enable the Earth Engine API if prompted.

Complete the noncommercial eligibility verification.

Once registration is complete, locate your Google Cloud Project ID in the Google Cloud Console. This is the project identifier that will be needed when initializing the Python API.

Keep track of this Project ID, as it will be required in subsequent steps.
   
### Step 3) Install Conda and configure the Python environment

Download and install the latest version of [Anaconda Distribution](https://www.anaconda.com/products/distribution) (or [Miniconda](https://www.anaconda.com/docs/getting-started/miniconda/main)).

**3.1 Create the Python environment**

Open Anaconda PowerShell Prompt using the Windows Start Menu. Navigate to the directory where you downloaded or cloned the manuscript scripts:

```powershell
cd C:/Users/your_folderpath
```

Run the environment setup script:

```powershell
python nasdm_setup.py
```

This script automatically creates a Conda environment named `nasdm` using Python 3.9 and installs the required scientific computing, geospatial, and modeling packages, along with the Earth Engine Python API.

Activate the environment:

```powershell
conda activate nasdm
```

**3.2 Authenticate the Google Earth Engine Python API**

Before running the manuscript scripts, authenticate the Google account associated with your registered noncommercial Earth Engine project (see Step 2).

With the `nasdm` environment activated, run:

```powershell
earthengine authenticate
```

Follow the browser prompts to sign in to your Google account and authorize the Earth Engine Python client. Once authentication is complete, your credentials will be stored locally and reused by subsequent Python sessions.

**Note:** Authentication is generally a one-time process for each local user environment. You do not need to manually copy or insert an access token into the manuscript scripts. The Earth Engine Python API automatically retrieves and refreshes authentication credentials as needed.

**3.3 Launch Jupyter Notebook**

With the `nasdm` environment still activated, launch Jupyter Notebook:

```powershell
python -m notebook
```

This will open a browser tab displaying the Jupyter Notebook Home page, which functions similarly to Windows File Explorer. Navigate to the directory containing the notebooks and scripts to begin working.

**3.4 Working with Jupyter Notebook**

Jupyter Notebook allows users to execute Python code interactively, one cell at a time. Each notebook contains a series of cells that can contain Python code, text, or documentation.

**Running notebook cells**

- **Run a cell:** Select the cell and click the **Run** button in the toolbar, or press `Shift + Enter`.
- **Run and advance:** Pressing `Shift + Enter` executes the selected cell and automatically moves to the next cell.
- **Run without advancing:** Press `Ctrl + Enter` to execute the selected cell while keeping it selected.
- **Edit a cell:** Double-click a cell or press `Enter` to enter edit mode.
- **Exit edit mode:** Press `Esc` to return to command mode.
- **Save your notebook:** Click the Save icon or press `Ctrl + S`.

**Common toolbar buttons**

| Button | Function |
|---|---|
| Run (▶) | Execute the currently selected cell. |
| Stop (■) | Interrupt a running cell. |
| Restart (↻) | Restart the Python kernel, clearing variables and resetting the current session. |
| Restart & Run All | Restart the kernel and execute all notebook cells sequentially. |
| Add Cell (+) | Insert a new cell into the notebook. |
| Cell Type | Change a cell between Code and Markdown. |
| Save (disk icon) | Save changes to the notebook. |

**Important considerations when running the manuscript notebooks**

1. Run cells sequentially from top to bottom unless otherwise specified. Many cells depend on variables, functions, or data loaded in earlier cells.
2. Make sure the `nasdm` Conda environment is activated before launching Jupyter Notebook.
3. Complete Earth Engine authentication before executing cells that access Google Earth Engine.
4. If the kernel is restarted, previously defined variables and imported packages are cleared. Rerun the necessary cells before continuing.
5. Allow cells to finish executing before proceeding, particularly those that download datasets, process spatial data, or train machine learning models.
6. Notebooks can be saved at any point during execution. Saving preserves the code and outputs, but does not preserve the active Python session or its variables.

**Tip:** A cell displaying `[*]` beside it is currently executing. Once execution finishes, this will be replaced by a number indicating the order in which the cell was executed.

### Step 4) Create Water Chemistry, Biological and Distance predictors
	
Once you have the Jupyter Notebook tab open in a browser, navigate to where you unziped the repository files (you are probably already there if you changed to your file directory in Conda)

Open the make_predictors.ipynb notebook

The example is currently configured to produce predictors for zebra mussels in Minnesota. Change these user supplied variables to produce predictors for other AIS or states.  


```
state_abbr = 'MN' (2-digit postal abbreviation)
state_name = 'Minnesota' (State name spelled out)
nas_id = 5 (NAS species id from USGS NAS database) 
nas_abbr = 'zm' (whatever you want to use as an abbreviation for your model taxa)
state_fip = '27' (State FIP identification number; Google it)
```
The `nas_id` variable can be identified using the [USGS Nonindigenous Aquatic Species (NAS) API Species List](https://nas.er.usgs.gov/api/v2/species).

4.1 Water quality predictors
Note: If you have already produced these for a state you do not need to recreate when you want to model a different taxon within that state. 

4.2 Waterbody data retrieval
Note: If you have already produced these for a state the script is set up to reuse existing assets.

4.2 Biological predictors

4.3 RSD predictors


**4.3.1 Initialize Earth Engine within your notebooks**

Although authentication only needs to be completed once, Earth Engine must be initialized at the beginning of each new Python session before making API requests.

make_predictors.ipynb and model.ipynob bot contain cells that initialize the GEE Python API using your cloud project id. 

After executing the cell, Jupyter will display a link to Google's Notebook Authenticator. Click this link to open the authentication page in your web browser.

These are the steps for creating the authentication token to paste back into your notebook:

Select your Google Cloud project

On the Notebook Authenticator page:

Verify that the correct Google account is displayed.

Select the Google Cloud project registered for your Earth Engine use. This can be the same project established during the noncommercial registration process in Step 2.

If prompted, create or configure an authentication project.

Click Generate Token.

Your Google account must have sufficient permissions on the selected authentication project (typically Owner or Editor, or the appropriate OAuth configuration permissions).

Authorize Earth Engine access

Google will open several additional browser pages:

Account selection: Select the Google account associated with your Earth Engine registration.

Unverified app warning: Google may display a warning indicating that the application has not been verified. If you are using your own authentication configuration, review the warning and select Continue to proceed.

Permissions: Review the requested permissions and select Continue to authorize access.

Copy the authorization verification code

After granting permission, Google will display an authorization verification code.

Copy the entire verification code.

Return to the original Jupyter Notebook browser tab.

Paste the code into the input prompt displayed beneath the authentication cell.

Press Enter to submit the code.

If authentication is successful, the notebook should display:

Successfully saved authorization token.

The Earth Engine Python API will store the resulting credentials locally so they can be reused in subsequent sessions.

For additional troubleshooting, refer to Google's [Earth Engine authentication and initialization documentation](https://developers.google.com/earth-engine/guides/auth).

**Important:** Never commit OAuth credentials, access tokens, or local authentication files to the public GitHub repository.

### Step 5) Upload locally created predictor rasters, background and positive training data to GEE
	
Go back to your GEE code editor and click on the Assets tab. Now click on the red NEW drop downdown menu.
First upload the .tif files.  You should have 3 to upload (Chemistry, Biological and Distance tifs)
		
Now, upload your background and positive training data shapefiles. You need to upload all files associated withe 	your shapefile. So highlight the .cpg, .dbf, .prj, .shp, and .shx otherwise GEE will give you a prompt about what 	you are missing.
	


### Step 6) Combine and Export Your Predictors in Google Earth Engine

1. Open `data_formater_GEE.js` in the Google Earth Engine Code Editor.

2. Import the predictor images you uploaded in the previous steps:
   - Locate the images in the **Assets** panel.
   - Click each image and use the **Import** button in the window that opens.
   - Rename the imported variables to `wq`, `bio`, `dist`, and `rsd`, corresponding to water quality, bioclimatic, distance, and remote sensing predictors, respectively.

3. Update the `state_abbr` and `taxa_abbr` variables to match your study state and target taxon.

4. Review the script to ensure that all predictor images are included and that the output image uses the correct variable names and band names.

5. Run the script. It combines the predictor images into a single multiband image and exports the resulting image to two destinations:
   - **Google Earth Engine Assets:** Saves the combined predictor image as an Earth Engine asset. This allows the image to be accessed directly in future GEE scripts without repeating the combination process.
   - **Google Drive:** Exports the combined image as a GeoTIFF (`.tif`) to your Google Drive. This provides a local copy for use in the modeling workflow.

6. **Download the GeoTIFF from Google Drive:**
   - Open [Google Drive](https://drive.google.com/) using the Google account associated with your Earth Engine exports.
   - Locate the exported GeoTIFF. Check the filename for the correct state and taxon abbreviation.
   - If the export was sent to a specific Drive folder, navigate to that folder. Otherwise, check the root of your Drive.
   - Right-click the `.tif` file and select **Download**.
   - If Google Drive downloads the file as a compressed ZIP archive, extract the archive to access the `.tif` file.

7. **Save the GeoTIFF with the other predictor rasters:**
   - Move or copy the downloaded `.tif` into the predictor raster directory for the corresponding state and taxon.
   - Keep the filename consistent with the naming convention used by the modeling notebook.

   For example:

   ```text
   predictors/
   └── MN/
       ├── MN_ZM_predictor_stack.tif
       ├── MN_ZM_wq.tif
       ├── MN_ZM_bio.tif
       ├── MN_ZM_dist.tif
   ```

   The combined predictor stack should be available locally before proceeding to the modeling notebook.

### Step 7) Run the model

Now that you have all you predictors, open the model script notebook, replace the user defined variables with your information and run the rest of the cells to start modelling. 

