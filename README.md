# RAG-Based Clinical Trial QC Agent with R Shiny

This project is a Clinical Quality Control (QC) Agent powered by R Shiny and OpenAI's GPT models. It allows users to upload Clinical Study Reports (CSR), perform automated QC using a RAG (Retrieval-Augmented Generation) chatbot, and manage clinical data across 7 domains.

## Features

- **RAG-Powered Chatbot**: Ask questions about your uploaded PDF Clinical Study Reports. The agent retrieves context from the document to answer QC questions.
- **7 Data Domains**: Manage and edit data for Demographics, Adverse Events, Concomitant Meds, Labs, Vitals, ECG, and Disposition.
- **Editable Tables**: Directly edit clinical data within the application.
- **File Upload/Download**: Upload PDF reports and download modified data tables as CSV.

## Prerequisites

- R (version 4.0 or higher)
- OpenAI API Key

## Installation

1. Clone this repository.
2. Install the required R packages:

```r
install.packages(c("shiny", "bslib", "DT", "pdftools", "httr", "jsonlite", "stringr"))
```

## Usage

1. Open `app.R` in RStudio or run it from the terminal:
   ```r
   shiny::runApp("app.R")
   ```
2. **Upload a CSR**: Use the sidebar to upload a PDF file (e.g., a protocol or clinical study report).
3. **Enter API Key**: Input your OpenAI API key in the sidebar.
4. **Process Document**: Click "Process Document" to extract text.
5. **Chat**: Go to the "QC Chat Agent" tab to ask questions like "What is the primary endpoint?" or "Are there any safety signals?".
6. **Manage Data**: Go to the "Data Domains" tab to view and edit clinical data.

## Project Structure

- `app.R`: Main Shiny application file containing UI and Server logic.
- `R/rag_utils.R`: Helper functions for OpenAI API interaction and RAG logic.
- `data/`: Directory for storing sample data.
- `www/`: Directory for static assets.

## Note

This is a demo application. For production use, consider implementing a vector database (e.g., Pinecone, Chroma) for better retrieval of large documents.
