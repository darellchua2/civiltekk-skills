# Document generation specifications

> **Load rule:** read when generating the .docx or .md deliverable. Carries the format specifications and their error handling.

## Document Generation Specifications

### Word (.docx) Format Requirements

1. **Document Structure**
   - Cover page with company branding
   - Executive summary
   - Table of contents
   - Main content sections
   - Appendices for technical details
   - Terms and conditions

2. **Formatting Standards**
   - Professional header/footer with company logo
   - Consistent font styling (headings, body text)
   - Proper table formatting with borders and shading
   - Numbered sections and subsections
   - Page numbering

3. **Content Elements**
   - Professional tables for cost breakdowns
   - Inserted images (plans, drawings, charts)
   - Multi-level lists for specifications
   - Bold emphasis for key terms and figures
   - Professional terminology throughout

### Markdown (.md) Format Requirements

1. **Document Structure**
   - Heading hierarchy (H1, H2, H3)
   - Code blocks for technical specifications
   - Tables for cost breakdowns
   - List items for requirements

2. **Formatting Standards**
   - Consistent heading levels
   - Proper table formatting with alignment
   - Links to external references
   - Emphasis (bold, italic) for key points

3. **Content Elements**
   - Markdown tables for itemized costs
   - Code blocks for technical specifications
   - Ordered lists for requirements
   - Checklists for deliverables
   - Links to supporting documents

### Document Generation Errors

- **Word formatting issues**: Fall back to markdown-only format
- **Table rendering problems**: Use simplified table structures
- **Image insertion failures**: Provide alternative text descriptions
- **File size limits**: Compress images or split into multiple documents
