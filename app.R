library(shiny)
library(bslib)
library(DT)
library(pdftools)
library(httr)
library(jsonlite)
library(stringr)

# Load helper functions
source("R/rag_utils.R")

# UI Definition
ui <- page_sidebar(
  title = "Clinical Trial QC Agent",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  
  # Include custom CSS
  tags$head(
    tags$link(rel = "stylesheet", type = "text/css", href = "custom.css")
  ),
  
  sidebar = sidebar(
    fileInput("csr_file", "Upload Clinical Study Report (PDF)", 
              accept = c(".pdf")),
    textInput("openai_key", "OpenAI API Key", type = "password"),
    hr(),
    actionButton("process_doc", "Process Document", class = "btn-primary"),
    hr(),
    helpText("Uploaded Status:"),
    textOutput("upload_status")
  ),
  
  navset_card_underline(
    nav_panel("QC Chat Agent",
      layout_columns(
        col_widths = c(12),
        card(
          height = "600px",
          card_header("Chat with your Clinical Documents"),
          uiOutput("chat_history"),
          card_footer(
            layout_columns(
              col_widths = c(10, 2),
              textInput("user_query", NULL, placeholder = "Ask a QC question..."),
              actionButton("send_query", "Send", class = "btn-success")
            )
          )
        )
      )
    ),
    nav_panel("Data Domains (Editable)",
      layout_columns(
        col_widths = c(12),
        card(
          card_header("Clinical Data Domains"),
          selectInput("domain_select", "Select Domain:", 
                      choices = c("Demographics", "Adverse Events", "Concomitant Meds", 
                                  "Labs", "Vitals", "ECG", "Disposition")),
          DTOutput("domain_table"),
          downloadButton("download_data", "Download Data")
        )
      )
    )
  )
)

# Server Definition
server <- function(input, output, session) {
  
  # Reactive values to store state
  rv <- reactiveValues(
    chat_log = list(),
    doc_text = NULL,
    domain_data = list(
      "Demographics" = data.frame(
        SubjectID = c("101-001", "101-002", "101-003"),
        Age = c(45, 52, 38),
        Sex = c("M", "F", "M"),
        Race = c("White", "Asian", "Black"),
        stringsAsFactors = FALSE
      ),
      "Adverse Events" = data.frame(
        SubjectID = c("101-001", "101-002"),
        AETerm = c("Headache", "Nausea"),
        Severity = c("Mild", "Moderate"),
        stringsAsFactors = FALSE
      ),
      "Concomitant Meds" = data.frame(
        SubjectID = c("101-001", "101-003"),
        Medication = c("Aspirin", "Ibuprofen"),
        Dose = c("81mg", "200mg"),
        stringsAsFactors = FALSE
      ),
      "Labs" = data.frame(
        SubjectID = c("101-001", "101-002"),
        Test = c("Hemoglobin", "WBC"),
        Value = c(14.5, 6.8),
        Unit = c("g/dL", "10^9/L"),
        stringsAsFactors = FALSE
      ),
      "Vitals" = data.frame(
        SubjectID = c("101-001", "101-002", "101-003"),
        SystolicBP = c(120, 130, 118),
        DiastolicBP = c(80, 85, 78),
        Pulse = c(72, 68, 75),
        stringsAsFactors = FALSE
      ),
      "ECG" = data.frame(
        SubjectID = c("101-001", "101-002"),
        Result = c("Normal", "Abnormal - T wave inversion"),
        stringsAsFactors = FALSE
      ),
      "Disposition" = data.frame(
        SubjectID = c("101-001", "101-002", "101-003"),
        Status = c("Completed", "Discontinued", "Completed"),
        Reason = c(NA, "Adverse Event", NA),
        stringsAsFactors = FALSE
      )
    )
  )
  
  # Handle File Upload
  observeEvent(input$process_doc, {
    req(input$csr_file)
    
    withProgress(message = 'Processing PDF...', {
      tryCatch({
        text <- pdf_text(input$csr_file$datapath)
        rv$doc_text <- paste(text, collapse = "\n")
        output$upload_status <- renderText("Document processed successfully!")
      }, error = function(e) {
        output$upload_status <- renderText(paste("Error:", e$message))
      })
    })
  })
  
  # Handle Chat
  observeEvent(input$send_query, {
    req(input$user_query)
    req(input$openai_key)
    
    user_msg <- input$user_query
    
    # Add user message to chat
    rv$chat_log <- append(rv$chat_log, list(list(role = "user", content = user_msg)))
    updateTextInput(session, "user_query", value = "")
    
    # Call RAG Agent
    withProgress(message = 'Agent thinking...', {
      response <- get_rag_response(
        query = user_msg, 
        context = rv$doc_text, 
        api_key = input$openai_key
      )
    })
    
    # Add assistant response
    rv$chat_log <- append(rv$chat_log, list(list(role = "assistant", content = response)))
  })
  
  # Render Chat History
  output$chat_history <- renderUI({
    chat_ui <- lapply(rv$chat_log, function(msg) {
      if (msg$role == "user") {
        div(class = "d-flex justify-content-end mb-2",
            div(class = "bg-primary text-white p-2 rounded", style = "max-width: 70%;",
                msg$content))
      } else {
        div(class = "d-flex justify-content-start mb-2",
            div(class = "bg-light border p-2 rounded", style = "max-width: 70%;",
                markdown(msg$content)))
      }
    })
    do.call(tagList, chat_ui)
  })
  
  # Render Editable Table
  output$domain_table <- renderDT({
    req(input$domain_select)
    data <- rv$domain_data[[input$domain_select]]
    if(is.null(data)) {
      # Return empty frame if domain not initialized
      return(datatable(data.frame(Message = "No data for this domain")))
    }
    datatable(data, editable = TRUE, selection = 'none')
  })
  
  # Update data on edit
  observeEvent(input$domain_table_cell_edit, {
    info <- input$domain_table_cell_edit
    str(info)
    i <- info$row
    j <- info$col
    v <- info$value
    
    domain <- input$domain_select
    rv$domain_data[[domain]][i, j] <<- DT::coerceValue(v, rv$domain_data[[domain]][i, j])
  })
  
  # Download Handler
  output$download_data <- downloadHandler(
    filename = function() {
      paste(input$domain_select, "_QC_", Sys.Date(), ".csv", sep = "")
    },
    content = function(file) {
      write.csv(rv$domain_data[[input$domain_select]], file, row.names = FALSE)
    }
  )
}

shinyApp(ui, server)
