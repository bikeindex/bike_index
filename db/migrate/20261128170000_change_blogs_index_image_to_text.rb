class ChangeBlogsIndexImageToText < ActiveRecord::Migration[8.1]
  def up
    change_column :blogs, :index_image, :text
    change_column :blogs, :index_image_lg, :text
  end

  def down
    change_column :blogs, :index_image, :string, limit: 255
    change_column :blogs, :index_image_lg, :string, limit: 255
  end
end
