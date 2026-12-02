class BikeIndex.Organized extends BikeIndex
  constructor: ->
    # Only on the edit organization page, but no real reason to create another
    # coffeescript file
    $('.avatar-upload-field').change (event) ->
      name = event.target.files[0].name
      $(event.target).parent().find('.file-upload-text').text(name)
