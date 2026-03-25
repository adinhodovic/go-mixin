rule {
  match {
    kind = "alerting"
  }
  disable = ["promql/regexp"]
}
