# deer_bookclub_app

the deer bookclub app allows you to create bookclubs and upload epub books and invite others to buddyread digitally which lets people comment and highlight parts of the book.

##  TODO
- upload epubs and save them in the app so everytime they open the app, we load the epub books that have been saved.
    - User taps "Add book"
    - _pickEpubFile() opens the device file picker and gets the path to the copied file
    - User chooses .epub
    - _saveEpubLocally() -> create a directory in Documents folder called "deerbookclub" use .create and .copy to add the epub inside there
    - EPUB is copied into the app's documents directory
    - _saveBookPath()
    - Path is stored in SharedPreferences
    - _loadLocalBooks()
    - App can retrieve the saved paths later
