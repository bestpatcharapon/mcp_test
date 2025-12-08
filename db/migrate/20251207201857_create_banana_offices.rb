class CreateBananaOffices < ActiveRecord::Migration[8.1]
  def change
    create_table :banana_offices do |t|
      t.string :name
      t.string :location
      t.string :contact
      t.text :description

      t.timestamps
    end
  end
end
