class CatalogController < AuthenticatedController
  def show
    authorize :catalog, :show?
    @query = params[:query].to_s.strip
    @categories = CatalogQuery.call(business: Current.business, query: @query)
  end
end
