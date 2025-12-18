library(httr)
library(jsonlite)

# Function to call OpenAI Chat API
get_rag_response <- function(query, context, api_key) {
  if (is.null(context) || context == "") {
    return("Please upload and process a Clinical Study Report first.")
  }
  
  # Simple truncation to avoid token limits (approx 10k chars for safety in this demo)
  # In a real app, you would use embeddings and vector search here.
  max_len <- 20000
  if (nchar(context) > max_len) {
    # A naive retrieval: find the part of the text that mentions keywords from the query
    # This is a placeholder for semantic search
    context_snippet <- substr(context, 1, max_len) 
    # Ideally, we would search for the query terms in the text and extract a window around them
  } else {
    context_snippet <- context
  }
  
  system_prompt <- "You are an expert Clinical Quality Control (QC) Agent. 
  Your goal is to review Clinical Study Reports (CSR) and answer questions based ONLY on the provided context.
  If the answer is not in the context, say 'I cannot find this information in the document'.
  Be precise and cite sections if possible."
  
  messages <- list(
    list(role = "system", content = system_prompt),
    list(role = "user", content = paste("Context:\n", context_snippet, "\n\nQuestion: ", query))
  )
  
  response <- tryCatch({
    res <- POST(
      url = "https://api.openai.com/v1/chat/completions",
      add_headers(Authorization = paste("Bearer", api_key)),
      content_type_json(),
      body = toJSON(list(
        model = "gpt-3.5-turbo", # Or gpt-4 if available
        messages = messages,
        temperature = 0.2
      ), auto_unbox = TRUE),
      encode = "json"
    )
    
    stop_for_status(res)
    
    content(res)$choices[[1]]$message$content
  }, error = function(e) {
    return(paste("Error calling OpenAI API:", e$message))
  })
  
  return(response)
}
