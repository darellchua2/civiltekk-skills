# Atlassian (JIRA/Confluence) integration

> **Load rule:** read only when the client workspace is JIRA/Confluence. Carries the JIRA ticket field mapping, Confluence page creation, and their error handling.

## Atlassian Integration Workflow

### JIRA Ticket Creation

Create JIRA tickets with the following field mapping:

1. **Basic Fields**
   - Project: BD (Business Development)
   - Issue Type: Task or Story
   - Summary: "[Proposal/Quotation] - Client Name - Project Name"
   - Description: Include comprehensive summary with:
     * Document overview
     * Key specifications extracted
     * Cost breakdown summary
     * Timeline and milestones
     * Stakeholder information
   - Priority: Set based on urgency and deal value
   - Labels: Add relevant tags (construction, proposal, quotation, client-name)

2. **Custom Fields**
   - Client Name: Text field
   - Estimated Value: Currency field
   - Project Type: Dropdown (commercial, residential, industrial, infrastructure)
   - Due Date: Date picker
   - Document Type: Dropdown (proposal, quotation, RFQ, RFP)
   - Status: Dropdown (draft, submitted, under-review, awarded, lost)

3. **Attachments**
   - Generated .docx files
   - Generated .md files
   - Original technical documents
   - Supporting calculations and schedules

### Confluence Page Creation

Create Confluence pages with proper structure:

1. **Page Setup**
   - Space: BD (Business Development) or client-specific space
   - Title: "Client Name - Project Name - Proposal/Quotation"
   - Parent Page: Organize by client or project phase

2. **Content Structure**
   - Executive Summary
   - Project Overview
   - Technical Specifications
   - Cost Breakdown Table
   - Timeline and Milestones
   - Stakeholder Information
   - Risk Assessment
   - Supporting Documents section with links

3. **Linking and Metadata**
   - Link to JIRA ticket using JIRA macro
   - Add appropriate labels for filtering
   - Set page restrictions as needed
   - Include version history for tracking changes

4. **Document Formatting**
   - Use table of contents macro for navigation
   - Include expand/collapse sections for detailed specifications
   - Use status macros to track document state
   - Add page properties macro for metadata

### JIRA Integration Errors

- **Field mapping failures**: Provide clear error messages with field names
- **Attachment size limits**: Suggest splitting documents or using cloud storage
- **Permission issues**: Recommend user authentication checks
- **API rate limits**: Suggest batching or retry with delays
- **Manual workaround**: Provide step-by-step instructions for manual ticket creation

### Confluence Integration Errors

- **Space access issues**: Verify permissions and suggest alternative spaces
- **Page title conflicts**: Recommend adding dates or unique identifiers
- **Formatting failures**: Suggest markdown-only fallback
- **Link creation errors**: Provide manual linking instructions
