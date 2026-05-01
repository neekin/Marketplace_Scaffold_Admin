import { Alert, Button, Form, Input } from "antd"
import { LockOutlined, UserOutlined } from "@ant-design/icons"
import { useEffect } from "react"

import type { SessionFormErrors } from "@/admin/types"

export interface SessionFormValues {
  username: string
  password: string
}

interface SessionCredentialsFormProps {
  submitLabel: string
  submitting: boolean
  initialUsername?: string
  errorMessage?: string | null
  errors?: SessionFormErrors
  onSubmit: (values: SessionFormValues) => void
}

export function SessionCredentialsForm({
  submitLabel,
  submitting,
  initialUsername,
  errorMessage,
  errors,
  onSubmit,
}: SessionCredentialsFormProps) {
  const [form] = Form.useForm<SessionFormValues>()

  useEffect(() => {
    form.setFieldsValue({
      username: initialUsername ?? "",
      password: "",
    })
  }, [form, initialUsername])

  return (
    <Form<SessionFormValues>
      form={form}
      layout="vertical"
      size="large"
      className="admin-session-form"
      onFinish={onSubmit}
      autoComplete="off"
    >
      {errorMessage ? (
        <Alert
          type="error"
          showIcon
          className="admin-session-alert"
          message={errorMessage}
        />
      ) : null}

      <Form.Item
        label="登录账号"
        name="username"
        validateStatus={errors?.username?.length ? "error" : undefined}
        help={errors?.username?.[0]}
        rules={[{ required: true, message: "请输入登录账号" }]}
      >
        <Input
          prefix={<UserOutlined />}
          placeholder="请输入账号，例如 admin"
        />
      </Form.Item>

      <Form.Item
        label="登录密码"
        name="password"
        validateStatus={errors?.password?.length ? "error" : undefined}
        help={errors?.password?.[0]}
        rules={[{ required: true, message: "请输入登录密码" }]}
      >
        <Input.Password
          prefix={<LockOutlined />}
          placeholder="请输入登录密码"
        />
      </Form.Item>

      <Form.Item className="admin-session-submit-row">
        <Button type="primary" htmlType="submit" block loading={submitting}>
          {submitLabel}
        </Button>
      </Form.Item>
    </Form>
  )
}
