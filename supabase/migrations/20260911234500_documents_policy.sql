CREATE POLICY "Users can manage their own documents" ON documents FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id); ALTER TABLE documents ENABLE ROW LEVEL SECURITY;
